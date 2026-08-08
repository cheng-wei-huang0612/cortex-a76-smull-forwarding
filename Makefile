SHELL := /bin/bash

CC ?= gcc
CXX ?= g++
CYCLES ?= PERF
OBJDUMP ?= objdump

BUILD_DIR := build
PERF_TARGET := $(BUILD_DIR)/perf_smullforwarding
PERF_SOURCES := \
	perf/bench.c \
	perf/kernels.S \
	frameworks/aarch64-bench/hal/hal.c

CPPFLAGS += -Iperf -Iframeworks/aarch64-bench/hal
CFLAGS += -O3 -g -std=c11 -fomit-frame-pointer -Wall -Wextra -Wshadow -Wpointer-arith

ifeq ($(CYCLES),PERF)
COUNTER_FLAGS := -DPERF_CYCLES
else ifeq ($(CYCLES),PMU)
COUNTER_FLAGS := -DPMU_CYCLES
else
$(error CYCLES must be PERF or PMU)
endif

.PHONY: all perf-build ocxtal-build disasm perf-disasm ocxtal-disasm clean

all: perf-build ocxtal-build

perf-build: $(PERF_TARGET)

$(PERF_TARGET): $(PERF_SOURCES)
	mkdir -p $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(COUNTER_FLAGS) $(PERF_SOURCES) -o $@

ocxtal-build:
	$(MAKE) -C frameworks/insn_bench_aarch64 SMULL_FORWARDING_ONLY=1

disasm: perf-disasm

perf-disasm: $(PERF_TARGET)
	$(OBJDUMP) -dr --no-show-raw-insn $(PERF_TARGET) > $(BUILD_DIR)/perf_smullforwarding.disasm

ocxtal-disasm: ocxtal-build
	$(OBJDUMP) -dr --no-show-raw-insn \
		frameworks/insn_bench_aarch64/src/insn_bench_aarch64 \
		> $(BUILD_DIR)/ocxtal_smullforwarding.disasm

clean:
	rm -rf $(BUILD_DIR)
	$(MAKE) -C frameworks/insn_bench_aarch64 clean
