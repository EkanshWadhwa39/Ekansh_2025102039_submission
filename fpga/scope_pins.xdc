# Oscilloscope outputs on an expansion header.
# Filled 30 Nov 2026: M14, M16, L15, L16 = servo0-3 header signals in the official RealDigital file.
# LVCMOS33 as in the official file.
#   scope[0] = adder clock, scope[1] = Cin, scope[2] = sum[3] (cla4) / sum[7] (simd8), scope[3] = cout
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {scope[0]}]
set_property -dict {PACKAGE_PIN M16 IOSTANDARD LVCMOS33} [get_ports {scope[1]}]
set_property -dict {PACKAGE_PIN L15 IOSTANDARD LVCMOS33} [get_ports {scope[2]}]
set_property -dict {PACKAGE_PIN L16 IOSTANDARD LVCMOS33} [get_ports {scope[3]}]
