@echo off
cd /d "%~dp0"
if exist work rmdir /S /Q work
if exist work exit /b 1
vlib work
if errorlevel 1 exit /b 1
vlog -sv ../../../src/crc_engine.sv ../../../src/crc_datapath.sv ../../../src/crc_controller.sv ../../../src/crc_core.sv ../../rtl/crc_fpga_demo.sv ../top.sv
if errorlevel 1 exit /b 1
vlog ../tb/tb.v
if errorlevel 1 exit /b 1
exit /b 0
