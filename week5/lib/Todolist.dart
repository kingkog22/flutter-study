import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: TodoPage(), // 기존 Hello World 대신 할 일 목록
      ),
    );
  }
}

// 할 일 목록 화면
class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  List<String> todos = []; // 할 일 저장
  List<bool> checked = []; // 완료 여부 저장

  TextEditingController controller = TextEditingController();

  // 할 일 추가
  void addTodo() {
    if (controller.text.trim().isEmpty) return;

    setState(() {
      todos.add(controller.text.trim());
      checked.add(false);
      controller.clear();
    });
  }

  // 할 일 삭제
  void deleteTodo(int index) {
    setState(() {
      todos.removeAt(index);
      checked.removeAt(index);
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 40),

          const Text(
            '오늘의 할 일',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 20),

          // 입력창과 추가 버튼
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: '할 일을 입력하세요',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => addTodo(),
                ),
              ),

              const SizedBox(width: 10),

              ElevatedButton(onPressed: addTodo, child: const Text('추가')),
            ],
          ),

          const SizedBox(height: 20),

          // 할 일 목록
          Expanded(
            child: ListView.builder(
              itemCount: todos.length,
              itemBuilder: (context, index) {
                return Card(
                  child: ListTile(
                    leading: Checkbox(
                      value: checked[index],
                      onChanged: (value) {
                        setState(() {
                          checked[index] = value ?? false;
                        });
                      },
                    ),

                    title: Text(
                      todos[index],
                      style: TextStyle(
                        decoration: checked[index]
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),

                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => deleteTodo(index),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
