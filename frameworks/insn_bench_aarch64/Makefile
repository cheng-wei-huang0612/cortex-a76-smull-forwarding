
CXX := g++
CXXFLAGS := -std=c++11 -Wall -Wextra -Wno-unused-variable -Og -mcpu=native

ifeq ($(SMULL_FORWARDING_ONLY),1)
CXXFLAGS += -DSMULL_FORWARDING_ONLY
endif

all: utils/utils.o xbyak_aarch64/lib/libxbyak_aarch64.a
	$(MAKE) CXX=$(CXX) CXXFLAGS="$(CXXFLAGS)" -C src all
	$(MAKE) CXX=$(CXX) CXXFLAGS="$(CXXFLAGS)" -C extra all

utils/utils.o: utils/utils.cc utils/utils.h
	$(MAKE) CXX=$(CXX) CXXFLAGS="$(CXXFLAGS)" -C utils utils.o

xbyak_aarch64/lib/libxbyak_aarch64.a:
	$(MAKE) CXX=$(CXX) -C xbyak_aarch64

clean:
	$(MAKE) -C src clean
	$(MAKE) -C extra clean

-include $(SRCS:cc=d)

.PHONY: all
