import 'package:flutter/material.dart';

void main() => runApp(const Week05App());

class Week05App extends StatelessWidget {
  const Week05App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const TaskPage(),
    );
  }
}

class TaskPage extends StatefulWidget {
  const TaskPage({super.key});

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  final List<String> _titles = ['5주차 강의 복습', '상태 흐름도 작성'];

  // AC1: 두 항목의 초기 완료 상태
  final List<bool> _done = [false, false];

  // AC3: 원본 상태에서 남은 할 일 수 계산
  int get _remaining {
    return _done.where((done) => !done).length;
  }

  // AC2: 완료 및 취소 상태 전환
  void _toggleDone(int index) {
    setState(() {
      _done[index] = !_done[index];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('나의 할 일')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '남은 할 일: $_remaining',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _titles.length; i++)
            Card(
              child: ListTile(
                leading: Icon(
                  _done[i] ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: _done[i] ? Colors.teal : Colors.grey,
                ),
                title: Text(_titles[i]),
                trailing: TextButton(
                  onPressed: () => _toggleDone(i),
                  child: Text(_done[i] ? '취소' : '완료'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
