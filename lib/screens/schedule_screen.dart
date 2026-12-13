import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../models/schedule.dart';
import '../services/api_service.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  bool _isLoading = true;
  String? _error;
  ScheduleData? _schedule;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ApiService().getSchedule();

      if (!mounted) return;

      setState(() {
        _schedule = data;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
            e.response?.data['message']?.toString() ??
            'Network error. Please try again.';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Something went wrong. Please try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadSchedule,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_schedule == null || _schedule!.weeklySchedule.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 48,
              color: Colors.grey,
            ),
            SizedBox(height: 12),
            Text('No schedule available.'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSchedule,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildStudentCard(),

          const SizedBox(height: 16),

          const Text(
            'Weekly Schedule',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          ..._schedule!.weeklySchedule.map(
            (day) => _buildDayCard(day),
          ),

          const SizedBox(height: 16),

          _buildSummaryCard(),
        ],
      ),
    );
  }

  Widget _buildStudentCard() {
    final student = _schedule!.student;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 28,
              child: Icon(
                Icons.person,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student['name']?.toString() ?? 'Student',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (student['student_id'] != null)
                    Text(
                      'Student ID: ${student['student_id']}',
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCard(DaySchedule day) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: const Icon(
          Icons.calendar_today_outlined,
        ),
        title: Text(
          day.day,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${day.classes.length} class${day.classes.length == 1 ? '' : 'es'}',
        ),
        children: [
          if (day.classes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No classes scheduled.',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            )
          else
            ...day.classes.map(
              (classItem) => _buildClassItem(classItem),
            ),
        ],
      ),
    );
  }

  Widget _buildClassItem(Map<String, dynamic> classItem) {
    final subject =
        classItem['subject']?.toString() ??
        classItem['course']?.toString() ??
        classItem['name']?.toString() ??
        'Class';

    final timeStart =
        classItem['time_start']?.toString() ?? '';

    final timeEnd =
        classItem['time_end']?.toString() ?? '';

    final room =
        classItem['room']?.toString() ??
        classItem['location']?.toString();

    final instructor =
        classItem['instructor']?.toString();

    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.school_outlined),
      ),
      title: Text(
        subject,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (timeStart.isNotEmpty || timeEnd.isNotEmpty)
            Text('$timeStart - $timeEnd'),

          if (room != null && room.isNotEmpty)
            Text('Room: $room'),

          if (instructor != null && instructor.isNotEmpty)
            Text('Instructor: $instructor'),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final summary = _schedule!.summary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.summarize_outlined),
                SizedBox(width: 8),
                Text(
                  'Summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const Divider(),

            if (summary.isEmpty)
              const Text(
                'No summary available.',
                style: TextStyle(
                  color: Colors.grey,
                ),
              )
            else
              ...summary.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _formatLabel(entry.key),
                        ),
                      ),
                      Text(
                        entry.value.toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatLabel(String text) {
    return text
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }
}