################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
C_SRCS += \
../source/Seh500-Project.c \
../source/semihost_hardfault.c 

S_SRCS += \
../source/Grip.s 

C_DEPS += \
./source/Seh500-Project.d \
./source/semihost_hardfault.d 

OBJS += \
./source/Grip.o \
./source/Seh500-Project.o \
./source/semihost_hardfault.o 


# Each subdirectory must supply rules for building sources it contributes
source/%.o: ../source/%.s source/subdir.mk
	@echo 'Building file: $<'
	@echo 'Invoking: MCU Assembler'
	arm-none-eabi-gcc -c -x assembler-with-cpp -D__REDLIB__ -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/board" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/source" -g3 -gdwarf-4 -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb -D__REDLIB__ -specs=redlib.specs -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '

source/%.o: ../source/%.c source/subdir.mk
	@echo 'Building file: $<'
	@echo 'Invoking: MCU C Compiler'
	arm-none-eabi-gcc -D__REDLIB__ -DCPU_MK66FN2M0VMD18 -DCPU_MK66FN2M0VMD18_cm4 -DSDK_OS_BAREMETAL -DSDK_DEBUGCONSOLE=1 -DCR_INTEGER_PRINTF -DPRINTF_FLOAT_ENABLE=0 -DSERIAL_PORT_TYPE_UART=1 -D__MCUXPRESSO -D__USE_CMSIS -DDEBUG -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/board" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/source" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/drivers" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/component/uart" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/device" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/CMSIS" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/component/serial_manager" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/component/lists" -I"/Users/tasbiarora/Desktop/basic/Seh500-Project/utilities" -O0 -fno-common -g3 -gdwarf-4 -Wall -c -ffunction-sections -fdata-sections -fno-builtin -fmerge-constants -fmacro-prefix-map="$(<D)/"= -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -mthumb -D__REDLIB__ -fstack-usage -specs=redlib.specs -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@:%.o=%.o)" -MT"$(@:%.o=%.d)" -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


clean: clean-source

clean-source:
	-$(RM) ./source/Grip.o ./source/Seh500-Project.d ./source/Seh500-Project.o ./source/semihost_hardfault.d ./source/semihost_hardfault.o

.PHONY: clean-source

