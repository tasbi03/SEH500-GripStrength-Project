/*
 * Seh500-Project.c
 * Grip strength trainer on FRDM-K66F
 * Name:Tasbi Tasbi
 * Student Number: 157082215
 */

#include <stdio.h>
#include <stdint.h>              // uint16_t
#include "board.h"
#include "peripherals.h"
#include "pin_mux.h"
#include "clock_config.h"
#include "fsl_debug_console.h"
#include "MK66F18.h"
#include "fsl_gpio.h"

/* function prototypes */
int      grip_process(int grip_raw);
int      grip_percent(int grip_raw);
int      grip_led_select(int level);
int      grip_filter(int current, int previous);
void     select_print_mode(void);
void     init_adc(void);
uint16_t read_adc(void);
void     SW3_GPIOA_IRQHANDLER(void);
void     PORTA_IRQHandler(void);

/* ADC1 on PTB6 (A1 = ADC1_SE12) (took help from AI)*/
void init_adc(void)
{
    /* enable clocks for ADC1 and PORTB */
    SIM->SCGC3 |= SIM_SCGC3_ADC1_MASK;
    SIM->SCGC5 |= SIM_SCGC5_PORTB_MASK;

    /* PTB6 in analog mode, MUX = 0 -> ADC1_SE12 */
    PORTB->PCR[6] = 0;

    /* 12-bit, bus clock, divide by 4, software trigger */
    ADC1->CFG1 =
        ADC_CFG1_MODE(1)   |   /* 12-bit */
        ADC_CFG1_ADICLK(0) |   /* bus clock */
        ADC_CFG1_ADIV(2);      /* /4 */

    ADC1->SC2 = 0;             /* default settings, software trigger */
}

/* one ADC sample from channel 12 (PTB6 / A1) */
uint16_t read_adc(void)
{
    /* select ADC1 channel 12 */
    ADC1->SC1[0] = 12;

    /* wait for conversion to finish */
    while ((ADC1->SC1[0] & ADC_SC1_COCO_MASK) == 0) {
        /* busy wait */
    }

    return ADC1->R[0];         /* 0..4095 */
}

/* variables */
int rep_count      = 0;   /* number of “strong” grips */
int last_level     = 0;   /* previous grip level */
int print_mode     = 2;   /* 0=pause, 1=fast, 2=slow */
int print_counter  = 0;
int last_filtered  = 0;
volatile int need_mode_prompt = 0;

void select_print_mode(void)
{
    PRINTF("Select print mode: f = fast, s = slow, p = pause\r\n");

    int ch = DbgConsole_Getchar();   /* blocks until a key is pressed */
    char c = (char)ch;

    if (c == 'f' || c == 'F') {
        print_mode = 1;
        PRINTF("Print mode: FAST\r\n");   /* if pressed 'f','F' Prints Fast */
    } else if (c == 's' || c == 'S') {    /* if pressed 's','S' Prints Fast */
        print_mode = 2;
        PRINTF("Print mode: SLOW\r\n");   /* if pressed 'p','P' Prints Fast */
    } else if (c == 'p' || c == 'P') {
        print_mode = 0;
        PRINTF("Print mode: PAUSE\r\n");
    } else {
        print_mode = 2;
        PRINTF("Unknown key '%c', using SLOW\r\n", c);
    }
}

int main(void)
{
    BOARD_InitBootPins();
    BOARD_InitBootClocks();
    BOARD_InitBootPeripherals();
#ifndef BOARD_INIT_DEBUG_CONSOLE_PERIPHERAL
    BOARD_InitDebugConsole();
#endif

    init_adc();

    PRINTF("\r\n--- Grip Trainer Start ---\r\n");
    select_print_mode();   /* Function before main to select the mode if interrups is pressed */

    while (1) {

        /* SW3 pressed - ask again for print mode */
        if (need_mode_prompt) {
            need_mode_prompt = 0;
            select_print_mode();
        }

        /* read raw value from potentiometer */
        uint16_t grip_raw = read_adc();

        /* simple low-pass filter (implemented in assembly) */
        int filtered = grip_filter(grip_raw, last_filtered);
        last_filtered = filtered;

        /* classify grip strength + percentage */
        int level = grip_process(filtered);
        int pct   = grip_percent(filtered);

        /* counts a rep when we go from weak to strong (level >= 2) */
        if ((level >= 2) && (last_level <= 1)) {
            rep_count++;
            PRINTF(">>> Reps = %d\r\n", rep_count);
        }
        last_level = level;

        /* printing depends on selected mode */
        if (print_mode == 1) {
            /* fast: print every loop */
            PRINTF("Grip = %d  (%d%%)  Level = %d  Reps = %d\r\n",
                   grip_raw, pct, level, rep_count);

        } else if (print_mode == 2) {
            /* slow: print once every ~50 loops */
            print_counter++;
            if (print_counter >= 50) {
                PRINTF("Grip = %d  (%d%%)  Level = %d  Reps = %d\r\n",
                       grip_raw, pct, level, rep_count);
                print_counter = 0;
            }
        }
        /* print_mode == 0 -> no live printing */


        /* chooses LED colour based on level */
        int led_code = grip_led_select(level);

        LED_RED_OFF();
        LED_GREEN_OFF();
        LED_BLUE_OFF();

        if (led_code == 1) {
            LED_RED_ON();
        } else if (led_code == 2) {
            LED_BLUE_ON();
        } else if (led_code == 3) {
            LED_GREEN_ON();
        }

        /* small delay so the output isn’t too fast */
        for (volatile int d = 0; d < 200000; d++) {
            __asm volatile ("nop");
        }
    }

    return 0;
}

/* SW3 interrupt (FRDMK66F: SW3 on PTA10) */
void SW3_GPIOA_IRQHANDLER(void)
{
    /* clear interrupt flag for PTA10 */
    GPIO_PortClearInterruptFlags(GPIOA, 1U << 10U);

    int old_reps = rep_count;

    /* reset session */
    rep_count     = 0;
    last_level    = 0;
    last_filtered = 0;

    /* tell main loop to ask for print mode again */
    need_mode_prompt = 1;

    PRINTF("\r\n*** Session reset. "
           "Previous reps = %d. Press f/s/p for new mode. ***\r\n",
           old_reps);
}

/* real vector name on K66 */
void PORTA_IRQHandler(void)
{
    SW3_GPIOA_IRQHANDLER();
}


/* -----------------------------------------------------------
   References
   -----------------------------------------------------------

   The ADC channel details for PTB6 (ADC1_SE12) and the usage of
   SIM_SCGC3 / SIM_SCGC5 clock gating registers were verified using
   the official Kinetis K66 Reference Manual. Register names such
   as ADC1_CFG1, ADC1_SC1n, and ADC1_SC2 follow the definitions
   provided in the documentation.

   Limited structural clarification—such as confirming instruction
   usage (e.g., LSRS for shift-based division) and assistance in
   organizing helper functions like grip_process() and
   grip_filter()—was obtained through AI assistance (ChatGPT).
   All logic, thresholds, and final implementation details were
   independently written and adapted by the author to meet course
   requirements.

   [1] NXP Semiconductors, "Kinetis K66 Sub-Family Reference Manual,"
       Document Number K66P144M180SF5RMV2, Rev. 2, Jan. 2020.

   [2] OpenAI, "ChatGPT," clarifications on ARM assembly syntax and
       function structuring, 2025.

   The LED logic flow and the general approach for GPIO access
   (on/off states, color mapping) align with concepts covered in
   SEH500 course labs, specifically the GPIO and Interrupt modules.
   No external code was used for those portions.

   [3] SEH500 Course Material – GPIO and Interrupt Labs,
       Seneca Polytechnic, 2025.


   All references have been included in accordance with IEEE
   citation expectations, as required by the course guidelines.
*/
