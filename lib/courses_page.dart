import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class CoursesPage extends StatefulWidget {
  final int userId;
  final bool isTab;
  const CoursesPage({super.key, required this.userId, this.isTab = false});

  @override
  _CoursesPageState createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> with SingleTickerProviderStateMixin {
  List<dynamic> _courses = [];
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Config.getUri("courses.php?user_id=${widget.userId}"));
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['status'] == 'success') {
          if (mounted) {
            setState(() {
              _courses = result['data'] ?? [];
              _isLoading = false;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        debugPrint("Error loading courses: $e");
      }
    }
  }

  Future<void> _addOrEditCourse({Map<String, dynamic>? course}) async {
    final TextEditingController titleController = TextEditingController(text: course?['title'] ?? '');
    final TextEditingController codeController = TextEditingController(text: course?['code'] ?? '');
    final TextEditingController creditController = TextEditingController(text: course?['credit']?.toString() ?? '');
    String status = course?['status'] ?? 'not finished';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(course == null ? "Add New Course" : "Edit Course", style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: "Course Title", prefixIcon: Icon(Icons.title, color: Colors.deepPurple)),
                    ),
                    TextField(
                      controller: codeController,
                      decoration: const InputDecoration(labelText: "Course Code", prefixIcon: Icon(Icons.code, color: Colors.deepPurple)),
                    ),
                    TextField(
                      controller: creditController,
                      decoration: const InputDecoration(labelText: "Credits", prefixIcon: Icon(Icons.numbers, color: Colors.deepPurple)),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      value: status,
                      decoration: const InputDecoration(labelText: "Status", prefixIcon: Icon(Icons.check_circle_outline, color: Colors.deepPurple)),
                      items: const [
                        DropdownMenuItem(value: "finished", child: Text("Finished")),
                        DropdownMenuItem(value: "not finished", child: Text("Not Finished")),
                      ],
                      onChanged: (val) => setDialogState(() => status = val!),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isEmpty) return;
                    final data = {
                      "action": course == null ? "add" : "edit",
                      "id": course?['id'],
                      "user_id": widget.userId,
                      "title": titleController.text,
                      "code": codeController.text,
                      "credit": int.tryParse(creditController.text) ?? 0,
                      "status": status
                    };
                    await http.post(Config.getUri("courses.php"), headers: {"Content-Type": "application/json"}, body: jsonEncode(data));
                    Navigator.pop(context);
                    _fetchCourses();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _updateProgress(int courseId, int currentProgress) async {
    int newProgress = currentProgress;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Update Progress"),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("$newProgress%", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                children: [25, 50, 75, 100].map((val) {
                  bool isDisabled = val < currentProgress;
                  return ChoiceChip(
                    label: Text("$val%"),
                    selected: newProgress == val,
                    onSelected: isDisabled ? null : (selected) {
                      if (selected) {
                        setDialogState(() => newProgress = val);
                      }
                    },
                    selectedColor: Colors.deepPurple,
                    disabledColor: Colors.grey[200],
                    labelStyle: TextStyle(color: newProgress == val ? Colors.white : (isDisabled ? Colors.grey : Colors.black)),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await http.post(Config.getUri("update_progress.php"), headers: {"Content-Type": "application/json"}, body: jsonEncode({"course_id": courseId, "progress": newProgress}));
              Navigator.pop(context);
              _fetchCourses();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCourse(int id) async {
    await http.post(Config.getUri("courses.php"), headers: {"Content-Type": "application/json"}, body: jsonEncode({"action": "delete", "id": id}));
    _fetchCourses();
  }

  @override
  Widget build(BuildContext context) {
    final ongoing = _courses.where((c) => c['status'] != 'finished').toList();
    final finished = _courses.where((c) => c['status'] == 'finished').toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.deepPurple, Colors.purpleAccent], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))],
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 90,
            title: const Text("My Courses", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 24)),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: const [
                Tab(text: "Ongoing"),
                Tab(text: "Finished"),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCourseList(ongoing, true),
                _buildCourseList(finished, false),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditCourse(),
        backgroundColor: Colors.deepPurple,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("New Course", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildCourseList(List<dynamic> courses, bool isOngoing) {
    if (courses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.library_books_rounded, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 15),
            Text("No ${isOngoing ? 'ongoing' : 'finished'} courses", style: TextStyle(color: Colors.grey[500], fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];
        double prog = (double.tryParse(course['progress']?.toString() ?? "0") ?? 0) / 100;
        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: isOngoing ? Colors.deepPurple.withOpacity(0.05) : Colors.green.withOpacity(0.05),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(course['title'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
                          Text(course['code'] ?? 'N/A', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                      child: Text("${course['credit']} Credits", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    )
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Progress", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                        Text("${(prog * 100).toInt()}%", style: TextStyle(fontWeight: FontWeight.bold, color: isOngoing ? Colors.deepPurple : Colors.green)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: prog, minHeight: 8,
                        backgroundColor: Colors.grey[100],
                        valueColor: AlwaysStoppedAnimation(isOngoing ? Colors.deepPurple : Colors.green),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Divider(height: 1),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _actionBtn(Icons.bar_chart_rounded, "Update", () => _updateProgress(int.tryParse(course['id'].toString()) ?? 0, (prog * 100).toInt())),
                        _actionBtn(Icons.edit_outlined, "Edit", () => _addOrEditCourse(course: course)),
                        _actionBtn(Icons.delete_outline_rounded, "Delete", () => _deleteCourse(int.tryParse(course['id'].toString()) ?? 0), isDestructive: true),
                      ],
                    )
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap, {bool isDestructive = false}) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: isDestructive ? Colors.redAccent : Colors.grey[700]),
      label: Text(label, style: TextStyle(color: isDestructive ? Colors.redAccent : Colors.grey[700], fontSize: 13)),
    );
  }
}
