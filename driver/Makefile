CONFIG_MODULE_SIG=n

ifeq ($(KERNELRELEASE), )
KERNELDIR ?= /lib/modules/$(shell uname -r)/build
PWD := $(shell pwd)
SAFE_BUILD_DIR ?= /tmp/wchisp_ch37x_build_$(shell id -u)_$(shell uname -r)

default:
	rm -rf "$(SAFE_BUILD_DIR)"
	mkdir -p "$(SAFE_BUILD_DIR)"
	cp -f ch37x.c Makefile "$(SAFE_BUILD_DIR)/"
	$(MAKE) -C "$(KERNELDIR)" M="$(SAFE_BUILD_DIR)" modules
	cp -f "$(SAFE_BUILD_DIR)/ch37x.ko" "$(PWD)/ch37x.ko"

clean:
	rm -rf "$(SAFE_BUILD_DIR)" *.mk .tmp_versions Module.symvers *.mod.c *.o *.ko .*.cmd Module.markers modules.order *.a *.mod

load:
	insmod ch37x.ko

unload:
	rmmod ch37x

install: default
	insmod ch37x.ko
	mkdir -p /lib/modules/$(shell uname -r)/kernel/drivers/usb/misc
	cp -f ./ch37x.ko /lib/modules/$(shell uname -r)/kernel/drivers/usb/misc/
	depmod -a

uninstall:
	rmmod ch37x
	rm -rf /lib/modules/$(shell uname -r)/kernel/drivers/usb/misc/ch37x.ko
	depmod -a
else
	obj-m := ch37x.o
endif
