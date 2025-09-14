# Goals
Implement a Modbus Simulator using flutter, to run on different devices.
Support windows/linux/android.
The simulator can act as both modbus master and slave.

# Communication
Only support serial communication, but may be extended for network in future.

# Modbus features
Only support register operations, but may be extended for more features in the future.

## Registers
User can specify count of registers, then manage data for them.
Data can be managed in different modes like HEX/BIT/OCT/ASCII, the mode is configured by register.

# Persistence
All config and state for a simulation can be read from or write to a yaml file.

# References
Always use context7 when I need code generation, setup or configuration steps, or
library/API documentation. This means you should automatically use the Context7 MCP
tools to resolve library id and get library docs without me having to explicitly ask.

## Flutter
When generating codes about Flutter, use library /flutter/website for API and docs.

