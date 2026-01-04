import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class TasksPage extends StatefulWidget {
  final int userId;
  final bool isTab;
  const TasksPage({super.key, required this.userId, this.isTab = false});

  @override
  _TasksPageState createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> with SingleTickerProviderStateMixin {
  List<dynamic> _tasks = [];
  List<dynamic> _courses = [];
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchTasks();
    _fetchCourses();
  }

  Future<void> _fetchTasks() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Config.getUri("tasks.php?user_id=${widget.userId}"));
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['status'] == 'success') {
          if (mounted) {
            setState(() {
              _tasks = result['data'] ?? [];
              _isLoading = false;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchCourses() async {
    try {
      final response = await http.get(Config.getUri("courses.php?user_id=${widget.userId}"));
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['status'] == 'success') {
          if (mounted) setState(() => _courses = result['data'] ?? []);
        }
      }
    } catch (e) {
      debugPrint("Error courses: $e");
    }
  }

  Future<void> _addOrEditTask({Map<String, dynamic>? task}) async {
    final TextEditingController titleController = TextEditingController(text: task?['title'] ?? '');
    final TextEditingController descriptionController = TextEditingController(text: task?['description'] ?? '');
    final TextEditingController dateController = TextEditingController(text: task?['due_date'] ?? '');
    String priority = task?['priority'] ?? 'low';
    String status = task?['status'] ?? 'not completed';
    
    int? selectedCourseId;
    if (task?['course_id'] != null) {
      int id = int.tryParse(task!['course_id'].toString()) ?? 0;
      if (_courses.any((c) => (int.tryParse(c['id']?.toString() ?? "0") ?? 0) == id)) {
        selectedCourseId = id;
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(task == null ? "New Task" : "Edit Task", style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController, 
                      decoration: const InputDecoration(labelText: "Task Title", prefixIcon: Icon(Icons.title, color: Colors.deepPurple)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: "Description", prefixIcon: Icon(Icons.description, color: Colors.deepPurple), alignLabelWithHint: true),
                    ),
                    TextField(
                      controller: dateController,
                      readOnly: true,
                      decoration: const InputDecoration(labelText: "Due Date", prefixIcon: Icon(Icons.calendar_today, color: Colors.deepPurple)),
                      onTap: () async {
                        DateTime? pickedDate = await showDatePicker(
                            context: context, 
                            initialDate: DateTime.now(), 
                            firstDate: DateTime(2000), 
                            lastDate: DateTime(2101),
                        );
                        if (pickedDate != null) {
                          setDialogState(() => dateController.text = "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}");
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: priority,
                      decoration: const InputDecoration(labelText: "Priority", prefixIcon: Icon(Icons.priority_high, color: Colors.deepPurple)),
                      items: const [
                        DropdownMenuItem(value: "high", child: Text("High Priority")),
                        DropdownMenuItem(value: "low", child: Text("Low Priority")),
                      ],
                      onChanged: (val) => setDialogState(() => priority = val!),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int?>(
                      hint: const Text("Related Course"),
                      value: selectedCourseId,
                      decoration: const InputDecoration(labelText: "Course", prefixIcon: Icon(Icons.book, color: Colors.deepPurple)),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text("None / General")),
                        ..._courses.where((c) {
                          int cId = int.tryParse(c['id']?.toString() ?? "0") ?? 0;
                          if (selectedCourseId != null && cId == selectedCourseId) return true;
                          double p = double.tryParse(c['progress']?.toString() ?? "0") ?? 0;
                          return c['status'] != 'finished' && p < 100;
                        }).map((c) {
                          return DropdownMenuItem<int?>(
                            value: int.tryParse(c['id']?.toString() ?? ""), 
                            child: Text(c['title'] ?? 'Untitled'),
                          );
                        }).toList(),
                      ],
                      onChanged: (val) => setDialogState(() => selectedCourseId = val),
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
                      "action": task == null ? "add" : "edit",
                      "id": task?['id'],
                      "user_id": widget.userId,
                      "course_id": selectedCourseId,
                      "title": titleController.text,
                      "description": descriptionController.text,
                      "due_date": dateController.text,
                      "priority": priority,
                      "status": status
                    };
                    await http.post(Config.getUri("tasks.php"), headers: {"Content-Type": "application/json"}, body: jsonEncode(data));
                    Navigator.pop(context);
                    _fetchTasks();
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

  Future<void> _deleteTask(int id) async {
    await http.post(Config.getUri("tasks.php"), headers: {"Content-Type": "application/json"}, body: jsonEncode({"action": "delete", "id": id}));
    _fetchTasks();
  }

  Future<void> _toggleTaskStatus(Map<String, dynamic> task) async {
    String newStatus = task['status'] == 'completed' ? 'not completed' : 'completed';
    final data = {
      "action": "edit",
      "id": task['id'],
      "user_id": widget.userId,
      "course_id": task['course_id'],
      "title": task['title'],
      "due_date": task['due_date'],
      "priority": task['priority'],
      "status": newStatus
    };
    await http.post(Config.getUri("tasks.php"), headers: {"Content-Type": "application/json"}, body: jsonEncode(data));
    _fetchTasks();
  }

  String _calculateDaysLeft(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return "No Date";
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = date.difference(DateTime(now.year, now.month, now.day)).inDays;
      if (difference < 0) return "Overdue";
      if (difference == 0) return "Today";
      if (difference == 1) return "Tomorrow";
      return "$difference Days Left";
    } catch(e) {
      return "Invalid Date";
    }
  }

  Color _getStatusColor(String status) {
    if (status == "Overdue") return Colors.red;
    if (status == "Today") return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final pending = _tasks.where((t) => t['status'] != 'completed').toList();
    final completed = _tasks.where((t) => t['status'] == 'completed').toList();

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
            title: const Text("My Tasks", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 24)),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: const [
                Tab(text: "To Do"),
                Tab(text: "Completed"),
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
                _buildTaskList(pending, false),
                _buildTaskList(completed, true),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditTask(),
        backgroundColor: Colors.deepPurple,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("New Task", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildTaskList(List<dynamic> tasksList, bool isCompletedList) {
    if (tasksList.isEmpty) {
       return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isCompletedList ? Icons.check_circle_outline : Icons.task_alt, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 15),
            Text(isCompletedList ? "No completed tasks yet" : "No pending tasks! Great job.", style: TextStyle(color: Colors.grey[500], fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: tasksList.length,
      itemBuilder: (context, index) {
        final task = tasksList[index];
        bool isHigh = task['priority'] == 'high';
        String dayStatus = _calculateDaysLeft(task['due_date']);
        Color dateColor = isCompletedList ? Colors.grey : _getStatusColor(dayStatus);

        return Container(
          margin: const EdgeInsets.only(bottom: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
            border: Border(left: BorderSide(color: isHigh && !isCompletedList ? Colors.redAccent : Colors.transparent, width: 4))
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: GestureDetector(
                        onTap: () => _toggleTaskStatus(task),
                        child: Container(
                          width: 24, height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCompletedList ? Colors.green : Colors.transparent,
                            border: Border.all(color: isCompletedList ? Colors.transparent : Colors.grey[400]!, width: 2)
                          ),
                          child: isCompletedList ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task['title'] ?? "Untitled",
                            style: TextStyle(
                              fontSize: 16, 
                              fontWeight: FontWeight.bold,
                              decoration: isCompletedList ? TextDecoration.lineThrough : null,
                              color: isCompletedList ? Colors.grey : Colors.black87
                            ),
                          ),
                          const SizedBox(height: 5),
                          if (task['course_title'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(5)),
                            child: Text(task['course_title'], style: TextStyle(fontSize: 11, color: Colors.grey[700])),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: dateColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(dayStatus, style: TextStyle(color: dateColor, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        if (isHigh && !isCompletedList)
                          const Padding(
                            padding: EdgeInsets.only(top: 5),
                            child: Text("High Priority", style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                          )
                      ],
                    )
                  ],
                ),
                if (!isCompletedList)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                         IconButton(
                           icon: Icon(Icons.edit_outlined, size: 20, color: Colors.grey[600]),
                           onPressed: () => _addOrEditTask(task: task),
                           constraints: const BoxConstraints(),
                           padding: EdgeInsets.zero,
                         ),
                         const SizedBox(width: 15),
                         IconButton(
                           icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
                           onPressed: () => _deleteTask(int.tryParse(task['id'].toString()) ?? 0),
                           constraints: const BoxConstraints(),
                           padding: EdgeInsets.zero,
                         ),
                      ],
                    ),
                  )
              ],
            ),
          ),
        );
      },
    );
  }
}
