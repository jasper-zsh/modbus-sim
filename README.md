Modbus Simulator (Flutter)

Features
- Master/Slave roles over Modbus RTU (register ops only)
- Register map with per-register display mode (HEX/BIT/DEC/ASCII)
- Per-register name and description (editable, YAML-persisted)
- YAML import/export of full config and state
- Serial abstraction with in-memory mock link (`mock://A` and `mock://B`)
- Targets Windows/Linux/Android (serial backends pluggable)

Getting Started
1) Ensure Flutter SDK is installed and desktop platforms enabled.
2) Run the app:
   - `flutter run -d windows` or `-d linux` or `-d android`

Usage
- Config tab: choose role (master/slave), select port (mock ports provided), set serial params and unit/slave ID, start/stop.
- Registers tab: set register count, edit values and display mode. In Master mode, quick actions to read/write are available.
- Console tab: see TX/RX logs.

YAML Persistence
- Use the buttons on Config tab to Export current config to YAML text, or Load from pasted YAML content. See `example/sim.yaml`.

Serial Backends (to implement)
- Windows/Linux: consider `flutter_libserialport` for enumerating/opening COM/tty ports.
- Android: consider `usb_serial` or similar USB-Serial plugins. Bridge via a `SerialManager` adapter under `lib/src/services/serial.dart`.

Architecture Overview
- Core Modbus RTU (CRC, frame encode/decode) in `lib/src/modbus/`.
- Register model and map in `lib/src/models/`.
- YAML persistence in `lib/src/services/persistence.dart`.
- UI in `lib/src/ui/` with simple state holder `lib/src/state/sim_state.dart`.

Notes
- Only register operations implemented (FC 0x03 and 0x06).
- Network Modbus (TCP) can be added later via a new transport adapter.
