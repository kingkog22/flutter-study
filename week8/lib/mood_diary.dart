import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: SafeArea(child: MoodPage())),
    );
  }
}

// 감정 기록 화면
class MoodPage extends StatefulWidget {
  const MoodPage({super.key});

  @override
  State<MoodPage> createState() => _MoodPageState();
}

class _MoodPageState extends State<MoodPage> {
  // 감정 목록
  final List<String> moods = ['😊', '😐', '😢', '😡', '😴'];

  // 선택한 감정
  int selectedMood = 0;

  // 일기 입력창
  final TextEditingController controller = TextEditingController();

  // 저장한 기록
  List<String> records = [];

  // 감정 선택
  void selectMood(int index) {
    setState(() {
      selectedMood = index;
    });
  }

  // 일기 저장
  void saveDiary() {
    String text = controller.text.trim();

    if (text.isEmpty) return;

    setState(() {
      records.add('${moods[selectedMood]} $text');
      controller.clear();
    });
  }

  // 기록 삭제
  void deleteDiary(int index) {
    setState(() {
      records.removeAt(index);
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
          const SizedBox(height: 20),

          const Text(
            '🌷 하루 감정 기록',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 30),

          const Text('오늘 기분은 어때?', style: TextStyle(fontSize: 18)),

          const SizedBox(height: 15),

          // 감정 선택 버튼
          Wrap(
            spacing: 10,
            children: List.generate(moods.length, (index) {
              return ElevatedButton(
                onPressed: () => selectMood(index),
                style: ElevatedButton.styleFrom(
                  backgroundColor: selectedMood == index
                      ? Colors.pink.shade100
                      : Colors.grey.shade200,
                ),
                child: Text(moods[index], style: const TextStyle(fontSize: 25)),
              );
            }),
          ),

          const SizedBox(height: 25),

          // 일기 입력창
          TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: '오늘은 어떤 하루였나요?',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 15),

          // 저장 버튼
          ElevatedButton(onPressed: saveDiary, child: const Text('기록 저장하기')),

          const SizedBox(height: 25),

          const Text(
            '저장한 감정 기록',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          // 저장한 기록 목록
          Expanded(
            child: ListView.builder(
              itemCount: records.length,
              itemBuilder: (context, index) {
                return Card(
                  child: ListTile(
                    title: Text(records[index]),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => deleteDiary(index),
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
