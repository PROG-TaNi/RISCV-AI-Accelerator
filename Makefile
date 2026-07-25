# ============================================================================
# RISC-V Single Cycle Processor with Memory-Mapped AI Accelerator
# Makefile for compilation, simulation, and testing
# ============================================================================

# Tool Configuration
IVERILOG = iverilog
VVP = vvp
GTKWAVE = gtkwave
PYTHON = python3

# Compiler Flags
IVERILOG_FLAGS = -g2012 -Wall
VVP_FLAGS = 

# Directory Paths
RTL_DIR = rtl
TB_DIR = tb
SIM_DIR = sim
SW_DIR = software
DOC_DIR = docs

# Source Files
RTL_SRCS = $(wildcard $(RTL_DIR)/*.sv)
TB_SRCS = $(wildcard $(TB_DIR)/*.sv)

# Color Output
RED = \033[0;31m
GREEN = \033[0;32m
YELLOW = \033[0;33m
BLUE = \033[0;34m
NC = \033[0m # No Color

# ============================================================================
# Main Targets
# ============================================================================

.PHONY: all clean help verify_tools test_all_units test_integration

# Default target
all: verify_tools
	@echo "$(GREEN)Build system ready!$(NC)"
	@echo "Run 'make help' for available targets"

# Help target
help:
	@echo "$(BLUE)========================================$(NC)"
	@echo "$(BLUE)RISC-V Processor Build System$(NC)"
	@echo "$(BLUE)========================================$(NC)"
	@echo ""
	@echo "$(YELLOW)Setup:$(NC)"
	@echo "  make verify_tools       - Check toolchain installation"
	@echo ""
	@echo "$(YELLOW)Module Testing:$(NC)"
	@echo "  make test_MODULE        - Test individual module (e.g., test_alu)"
	@echo "  make sim_MODULE         - Test module and open waveform viewer"
	@echo "  make test_all_units     - Run all unit tests"
	@echo ""
	@echo "$(YELLOW)Integration Testing:$(NC)"
	@echo "  make test_integration   - Run full system integration test"
	@echo "  make test_integration PROGRAM=name - Run with specific program"
	@echo ""
	@echo "$(YELLOW)Software Tools:$(NC)"
	@echo "  make asm_PROGRAM        - Assemble program to hex (e.g., asm_test_basic)"
	@echo ""
	@echo "$(YELLOW)Utilities:$(NC)"
	@echo "  make clean              - Remove build artifacts"
	@echo "  make clean_all          - Remove all generated files"
	@echo "  make list_modules       - List available modules"
	@echo ""

# ============================================================================
# Toolchain Verification
# ============================================================================

verify_tools:
	@echo "$(BLUE)Verifying toolchain...$(NC)"
	@echo -n "Checking for Icarus Verilog... "
	@which $(IVERILOG) > /dev/null 2>&1 && echo "$(GREEN)✓ Found$(NC)" || (echo "$(RED)✗ Not found$(NC)" && echo "$(RED)Install from: http://iverilog.icarus.com/$(NC)" && exit 1)
	@echo -n "Checking for VVP simulator... "
	@which $(VVP) > /dev/null 2>&1 && echo "$(GREEN)✓ Found$(NC)" || (echo "$(RED)✗ Not found$(NC)" && exit 1)
	@echo -n "Checking for GTKWave... "
	@which $(GTKWAVE) > /dev/null 2>&1 && echo "$(GREEN)✓ Found$(NC)" || echo "$(YELLOW)⚠ Not found (optional for waveform viewing)$(NC)"
	@echo -n "Checking for Python 3... "
	@which $(PYTHON) > /dev/null 2>&1 && echo "$(GREEN)✓ Found$(NC)" || (echo "$(RED)✗ Not found$(NC)" && exit 1)
	@echo ""
	@echo "$(GREEN)Tool versions:$(NC)"
	@echo -n "  Icarus Verilog: "
	@$(IVERILOG) -V 2>&1 | head -1 || echo "$(RED)Version check failed$(NC)"
	@echo -n "  Python: "
	@$(PYTHON) --version 2>&1 || echo "$(RED)Version check failed$(NC)"
	@echo ""
	@echo "$(GREEN)All required tools found!$(NC)"

# ============================================================================
# Module Compilation and Testing
# ============================================================================

# Test individual module
test_%:
	@echo "$(BLUE)========================================$(NC)"
	@echo "$(BLUE)Testing module: $*$(NC)"
	@echo "$(BLUE)========================================$(NC)"
	@mkdir -p $(SIM_DIR)
	@if [ ! -f "$(RTL_DIR)/$*.sv" ]; then \
		echo "$(RED)Error: Module $(RTL_DIR)/$*.sv not found$(NC)"; \
		exit 1; \
	fi
	@if [ ! -f "$(TB_DIR)/tb_$*.sv" ]; then \
		echo "$(RED)Error: Testbench $(TB_DIR)/tb_$*.sv not found$(NC)"; \
		exit 1; \
	fi
	@echo "$(YELLOW)Compiling...$(NC)"
	@$(IVERILOG) $(IVERILOG_FLAGS) \
		-I$(RTL_DIR) \
		-o $(SIM_DIR)/tb_$*.vvp \
		$(RTL_DIR)/$*.sv \
		$(TB_DIR)/tb_$*.sv
	@echo "$(YELLOW)Running simulation...$(NC)"
	@$(VVP) $(SIM_DIR)/tb_$*.vvp -lxt2
	@if [ -f "$(SIM_DIR)/tb_$*.vcd" ]; then \
		echo "$(GREEN)✓ Waveform saved to $(SIM_DIR)/tb_$*.vcd$(NC)"; \
	fi
	@echo "$(GREEN)========================================$(NC)"
	@echo "$(GREEN)Test completed!$(NC)"
	@echo "$(GREEN)========================================$(NC)"

# Test module and open waveform viewer
sim_%:
	@$(MAKE) test_$*
	@if [ -f "$(SIM_DIR)/tb_$*.vcd" ]; then \
		echo "$(YELLOW)Opening waveform viewer...$(NC)"; \
		$(GTKWAVE) $(SIM_DIR)/tb_$*.vcd & \
	else \
		echo "$(RED)No waveform file found$(NC)"; \
	fi

# List available modules
list_modules:
	@echo "$(BLUE)Available RTL modules:$(NC)"
	@for file in $(RTL_DIR)/*.sv; do \
		basename $$file .sv; \
	done

# ============================================================================
# Software Tools
# ============================================================================

# Assemble program to hex
asm_%:
	@echo "$(BLUE)Assembling program: $*$(NC)"
	@mkdir -p $(SIM_DIR)
	@if [ ! -f "$(SW_DIR)/$*.s" ]; then \
		echo "$(RED)Error: Assembly file $(SW_DIR)/$*.s not found$(NC)"; \
		exit 1; \
	fi
	@if [ ! -f "$(SW_DIR)/assembler.py" ]; then \
		echo "$(RED)Error: Assembler $(SW_DIR)/assembler.py not found$(NC)"; \
		exit 1; \
	fi
	@$(PYTHON) $(SW_DIR)/assembler.py $(SW_DIR)/$*.s -o $(SIM_DIR)/$*.hex
	@echo "$(GREEN)✓ Generated $(SIM_DIR)/$*.hex$(NC)"

# ============================================================================
# Integration Testing
# ============================================================================

# Integration test (default program: test_dot_product)
PROGRAM ?= test_dot_product

test_integration: asm_$(PROGRAM)
	@echo "$(BLUE)========================================$(NC)"
	@echo "$(BLUE)Running integration test: $(PROGRAM)$(NC)"
	@echo "$(BLUE)========================================$(NC)"
	@mkdir -p $(SIM_DIR)
	@echo "$(YELLOW)Compiling system...$(NC)"
	@$(IVERILOG) $(IVERILOG_FLAGS) \
		-I$(RTL_DIR) \
		-o $(SIM_DIR)/tb_system_top.vvp \
		$(RTL_DIR)/*.sv \
		$(TB_DIR)/tb_system_top.sv
	@echo "$(YELLOW)Running simulation...$(NC)"
	@$(VVP) $(SIM_DIR)/tb_system_top.vvp \
		+program=$(SIM_DIR)/$(PROGRAM).hex \
		-lxt2
	@echo "$(GREEN)========================================$(NC)"
	@echo "$(GREEN)Integration test completed!$(NC)"
	@echo "$(GREEN)========================================$(NC)"
	@if [ -f "$(SIM_DIR)/system.vcd" ]; then \
		echo "$(GREEN)Waveform: $(SIM_DIR)/system.vcd$(NC)"; \
	fi

# Integration test with waveform viewer
sim_integration: test_integration
	@if [ -f "$(SIM_DIR)/system.vcd" ]; then \
		echo "$(YELLOW)Opening waveform viewer...$(NC)"; \
		$(GTKWAVE) $(SIM_DIR)/system.vcd & \
	fi

# ============================================================================
# Batch Testing
# ============================================================================

# Run all unit tests
test_all_units:
	@echo "$(BLUE)========================================$(NC)"
	@echo "$(BLUE)Running all unit tests$(NC)"
	@echo "$(BLUE)========================================$(NC)"
	@failed=0; \
	passed=0; \
	for module in pc instruction_memory data_memory register_file alu \
	              immediate_gen control_unit branch_unit \
	              mac_unit mac_fsm mac_accelerator; do \
		if [ -f "$(RTL_DIR)/$$module.sv" ] && [ -f "$(TB_DIR)/tb_$$module.sv" ]; then \
			echo ""; \
			if $(MAKE) test_$$module 2>&1 | grep -q "PASS"; then \
				passed=$$((passed + 1)); \
			else \
				failed=$$((failed + 1)); \
				echo "$(RED)✗ $$module FAILED$(NC)"; \
			fi; \
		fi; \
	done; \
	echo ""; \
	echo "$(BLUE)========================================$(NC)"; \
	echo "$(BLUE)Test Summary$(NC)"; \
	echo "$(BLUE)========================================$(NC)"; \
	echo "$(GREEN)Passed: $$passed$(NC)"; \
	if [ $$failed -gt 0 ]; then \
		echo "$(RED)Failed: $$failed$(NC)"; \
		exit 1; \
	else \
		echo "$(RED)Failed: $$failed$(NC)"; \
		echo ""; \
		echo "$(GREEN)All tests passed!$(NC)"; \
	fi

# ============================================================================
# Cleanup
# ============================================================================

clean:
	@echo "$(YELLOW)Cleaning simulation artifacts...$(NC)"
	@rm -f $(SIM_DIR)/*.vvp
	@rm -f $(SIM_DIR)/*.vcd
	@rm -f $(SIM_DIR)/*.hex
	@rm -f $(SIM_DIR)/*.log
	@echo "$(GREEN)✓ Cleaned$(NC)"

clean_all: clean
	@echo "$(YELLOW)Removing all generated files...$(NC)"
	@rm -rf $(SIM_DIR)
	@echo "$(GREEN)✓ All clean$(NC)"

# ============================================================================
# Special Targets
# ============================================================================

# Compile all RTL modules (syntax check only)
compile_all:
	@echo "$(BLUE)Compiling all RTL modules...$(NC)"
	@mkdir -p $(SIM_DIR)
	@failed=0; \
	for file in $(RTL_SRCS); do \
		module=$$(basename $$file .sv); \
		echo -n "  $$module... "; \
		if $(IVERILOG) $(IVERILOG_FLAGS) -o $(SIM_DIR)/$$module.vvp $$file 2>&1 | grep -i "error"; then \
			echo "$(RED)✗ FAILED$(NC)"; \
			failed=$$((failed + 1)); \
		else \
			echo "$(GREEN)✓ OK$(NC)"; \
		fi; \
	done; \
	if [ $$failed -gt 0 ]; then \
		echo "$(RED)$$failed module(s) failed to compile$(NC)"; \
		exit 1; \
	else \
		echo "$(GREEN)All modules compiled successfully!$(NC)"; \
	fi

# ============================================================================
# End of Makefile
# ============================================================================
