import 'package:flutter/material.dart';
import '../ui/pages/config_page.dart';
import '../ui/pages/registers_page.dart';
import '../ui/pages/console_page.dart';
import '../state/sim_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final SimState _state = SimState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Modbus Simulator'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Config'),
              Tab(text: 'Registers'),
              Tab(text: 'Console'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ConfigPage(state: _state),
            RegistersPage(state: _state),
            ConsolePage(state: _state),
          ],
        ),
      ),
    );
  }
}

