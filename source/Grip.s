/*
 * Seh500-Project.c
 * Grip strength trainer on FRDM-K66F
 * Name:Tasbi Tasbi
 * Student Number: 157082215
 */

.syntax unified
    .cpu cortex-m4
    .thumb

    .text

    .global grip_process
    .type grip_process, %function

/* int grip_process(int grip_raw);
  r0 = grip_raw
  returns:
    0 = very weak
    1 = weak/medium
    2 = medium/strong
    3 = very strong
    Classifies the grip strength level based on ADC value.
       Returns 0–3.
 */
grip_process:
    push {r4, lr}          @ save registers

    mov  r4, r0            @ r4 = grip_raw

    mov  r1, #800          @ threshold 1
    cmp  r4, r1
    blt  level0_case       @ < 800 -level 0

    mov  r1, #1800         @ threshold 2
    cmp  r4, r1
    blt  level1_case       @ 800..1799 - level 1

    mov  r1, #2800         @ threshold 3
    cmp  r4, r1
    blt  level2_case       @ 1800..2799 - level 2

    b    level3_case       @ >= 2800 - level 3

level0_case:
    mov  r0, #0
    b    done

level1_case:
    mov  r0, #1
    b    done

level2_case:
    mov  r0, #2
    b    done

level3_case:
    mov  r0, #3

done:
    pop {r4, pc}           @ restore + return


    .global grip_percent
    .type grip_percent, %function

/* int grip_percent(int grip_raw);
  r0 = grip_raw (0..4095)
  returns:
    approx percentage 0..100
    percent = (grip_raw * 100) / 4096  (4096 ≈ 4095)
  Converts ADC reading (0–4095) into approx. 0–100%.
 */
grip_percent:
    push {r4, lr}          @ save r4 and return address

    mov  r4, r0            @ r4 = grip_raw (copy of input)

    @ if grip_raw <= 0, just return 0
    cmp  r4, #0
    ble  gp_zero           @ branch if r4 <= 0

    @ r0 = grip_raw * 100
    movs r1, #100          @ r1 = 100
    mul  r0, r4, r1        @ r0 = r4 * r1 = grip_raw * 100


    @ divide by 4096 (2^12) using right shift by 12 bits
    lsrs r0, r0, #12       @ r0 = r0 / 4096

    b    gp_done

gp_zero:
    movs r0, #0            @ return 0 if grip_raw <= 0

gp_done:
    pop  {r4, pc}          @ restore r4 and return

    .global grip_led_select
    .type grip_led_select, %function

/* grip_led_select()
       Maps grip level (0–3) to LED code:
       0=off, 1=red, 2=blue, 3=green.
 */
grip_led_select:
    push {lr}

    cmp r0, #0
    beq led_off

    cmp r0, #1
    beq led_red

    cmp r0, #2
    beq led_blue

    @ default = green
    movs r0, #3
    b led_done

led_off:
    movs r0, #0
    b led_done

led_red:
    movs r0, #1
    b led_done

led_blue:
    movs r0, #2
    b led_done

led_done:
    pop {pc}


    .global grip_filter
    .type grip_filter, %function

/* grip_filter() is a simple signal-smoothing
  function used to reduce noise in the raw ADC
  readings from the grip sensor.
  int grip_filter(int current, int previous);
  r0 = current raw reading
  r1 = previous filtered value

  filtered = (3 * previous + current) / 4
  Returns filtered value in r0.
 */
grip_filter:
    push {r4, lr}          @ save r4 and return address

    mov  r4, r1            @ r4 = previous

    adds r4, r4, r1        @ r4 = prev + prev = 2*prev
    adds r4, r4, r1        @ r4 = 3*prev
    adds r4, r4, r0        @ r4 = 3*prev + current

    lsrs r0, r4, #2        @ r0 = (3*prev + current) / 4

    pop  {r4, pc}          @ restore r4 and return

/* -----------------------------------------------------------
   References
   -----------------------------------------------------------

   The ADC channel details for PTB6 (ADC1_SE12) and the usage of
   SIM_SCGC3 / SIM_SCGC5 clock gating registers were verified using
   the official Kinetis K66 Reference Manual. Register names such
   as ADC1_CFG1, ADC1_SC1n, and ADC1_SC2 follow the definitions
   provided in the documentation.

   [1] NXP Semiconductors, "Kinetis K66 Sub-Family Reference Manual,"
       Document Number K66P144M180SF5RMV2, Rev. 2, Jan. 2020.

   The LED logic flow and the general approach for GPIO access
   (on/off states, color mapping) align with concepts covered in
   SEH500 course labs, specifically the GPIO and Interrupt modules.
   No external code was used for those portions.

   [2] SEH500 Course Material – GPIO and Interrupt Labs,
       Seneca Polytechnic, 2025.

   Limited structural clarification—such as confirming instruction
   usage (e.g., LSRS for shift-based division) and assistance in
   organizing helper functions like grip_process() and
   grip_filter()—was obtained through AI assistance (ChatGPT).
   All logic, thresholds, and final implementation details were
   independently written and adapted by the author to meet course
   requirements.

   [3] OpenAI, "ChatGPT," clarifications on ARM assembly syntax and
       function structuring, 2025.

   All references have been included in accordance with IEEE
   citation expectations, as required by the course guidelines.
*/
