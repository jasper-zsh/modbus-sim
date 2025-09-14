import 'package:flutter/material.dart';
import 'ui/home_page.dart';

class ModbusSimApp extends StatelessWidget {
  const ModbusSimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Modbus Simulator',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

