import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'config.dart';
import 'login_page.dart';
import 'courses_page.dart';
import 'tasks_page.dart';

class DashboardPage extends StatefulWidget {
  final int userId;
  final String userName;
  final bool isTab;

  const DashboardPage({
    super.key, 
    required this.userId, 
    required this.userName,
    this.isTab = false,
    this.onTabChange,
  });

  final Function(int)? onTabChange;

  @override
  _DashboardPageState createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, dynamic> _dashboardData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Config.getUri("get_dashboard_data.php?user_id=${widget.userId}"));
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['status'] == 'success') {
          if (mounted) {
            setState(() => _dashboardData = result['data']);
          }
        }
      }
    } catch (e) {
      print("Error fetching dashboard: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.deepPurple, Colors.purpleAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
            boxShadow: [
              BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5)),
            ],
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 90,
            title: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Hi, ${widget.userName} 👋", 
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)
                  ),
                  const Text("Let's check your progress!", 
                    style: TextStyle(fontSize: 14, color: Colors.white70)
                  ),
                ],
              ),
            ),
            actions: [
               Padding(
                 padding: const EdgeInsets.only(right: 15, top: 10),
                 child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2), 
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const LoginPage()), (route) => false
                    ),
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  ),
                 ),
               )
            ],
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchDashboardData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCards(),
                    const SizedBox(height: 30),
                    _buildSectionHeader("Academic Performance"),
                    const SizedBox(height: 15),
                    _buildChartSection(),
                    const SizedBox(height: 30),
                    _buildSectionHeader("Quick Actions"),
                    const SizedBox(height: 15),
                    _buildQuickActions(context),
                    const SizedBox(height: 50),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title, 
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: 0.5)
    );
  }

  Widget _buildSummaryCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _summaryCard("Total Courses", _dashboardData['total_courses'].toString(), Icons.menu_book_rounded, Colors.deepPurple)),
            const SizedBox(width: 15),
            Expanded(child: _summaryCard("Completed", _dashboardData['completed_courses'].toString(), Icons.verified_rounded, Colors.green)),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(child: _summaryCard("In Progress", _dashboardData['not_completed_courses'].toString(), Icons.timelapse_rounded, Colors.orangeAccent)),
            const SizedBox(width: 15),
            Expanded(child: _calculateAverageProgressCard()),
          ],
        ),
      ],
    );
  }

  Widget _calculateAverageProgressCard() {
    List<dynamic> progressList = _dashboardData['course_progress'] ?? [];
    double totalProgress = 0;
    if (progressList.isNotEmpty) {
      for (var item in progressList) {
        totalProgress += double.tryParse(item['progress_percentage']?.toString() ?? "0") ?? 0;
      }
      totalProgress /= progressList.length;
    }
    
    return _summaryCard("Avg. Progress", "${totalProgress.toInt()}%", Icons.show_chart_rounded, Colors.purpleAccent);
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE0E5EC),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 15),
          Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.black87)),
          const SizedBox(height: 5),
          Text(title, style: TextStyle(fontSize: 13, color: Colors.grey[500], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildChartSection() {
    List<dynamic> progressList = _dashboardData['course_progress'] ?? [];
    bool hasData = false;
    
    for(var item in progressList) {
       if((double.tryParse(item['progress_percentage']?.toString() ?? "0") ?? 0) > 0) {
         hasData = true;
         break;
       }
    }

    if (progressList.isEmpty) {
      return _emptyState("No registered courses found.");
    }

    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFFE0E5EC), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.5,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 50,
                startDegreeOffset: 180,
                borderData: FlBorderData(show: false),
                sections: progressList.map((item) {
                  double p = double.tryParse(item['progress_percentage']?.toString() ?? "0") ?? 0;
                  final isZero = p == 0;
                  final value = isZero ? 1.0 : p; 
                  final color = isZero 
                      ? Colors.grey[200]! 
                      : Colors.primaries[progressList.indexOf(item) % Colors.primaries.length];

                  return PieChartSectionData(
                    color: color,
                    value: value,
                    title: isZero ? "" : "${p.toInt()}%",
                    radius: isZero ? 20 : 60,
                    titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                    badgeWidget: isZero ? null : _Badge(item['title'], size: 40, color: color),
                    badgePositionPercentageOffset: .98,
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 30),
          if (!hasData)
             Text("Start your courses to see progress here!", style: TextStyle(color: Colors.grey[500], fontStyle: FontStyle.italic)),
          
          if (hasData)
          Column(
            children: progressList.map((item) {
              double p = double.tryParse(item['progress_percentage']?.toString() ?? "0") ?? 0;
              if (p == 0) return const SizedBox.shrink();
              int index = progressList.indexOf(item);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 12, height: 12, 
                      decoration: BoxDecoration(color: Colors.primaries[index % Colors.primaries.length], shape: BoxShape.circle)
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text("${p.toInt()}%", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.primaries[index % Colors.primaries.length])),
                  ],
                ),
              );
            }).toList(),
          )
        ],
      ),
    );
  }

  Widget _emptyState(String message) {
     return Container(
        height: 150,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey[200]!)
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline_rounded, size: 40, color: Colors.grey[300]),
            const SizedBox(height: 10),
            Text(message, style: TextStyle(color: Colors.grey[400])),
          ],
        ),
     );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        _quickActionBtn(context, "Manage Courses", Icons.add_rounded, Colors.deepPurple, () {
           if (widget.onTabChange != null) {
             widget.onTabChange!(1);
           } else {
             Navigator.push(context, MaterialPageRoute(builder: (context) => CoursesPage(userId: widget.userId, isTab: false)));
           }
        }),
        const SizedBox(width: 15),
        _quickActionBtn(context, "Manage Tasks", Icons.add_task_rounded, Colors.orange, () {
           if (widget.onTabChange != null) {
             widget.onTabChange!(2);
           } else {
             Navigator.push(context, MaterialPageRoute(builder: (context) => TasksPage(userId: widget.userId, isTab: false)));
           }
        }),
      ],
    );
  }

  Widget _quickActionBtn(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final double size;
  final Color color;

  const _Badge(
    this.text, {
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: size * 1.8,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(size),
        boxShadow: [
           BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Center(
        child: Text(
          text.length > 3 ? text.substring(0, 3).toUpperCase() : text,
          style: TextStyle(
            fontSize: size * 0.35,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}
