import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/sleep_provider.dart';
import '../models/sleep_session.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _sleepGoalHours = 8.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sleep Goals
            _buildSectionHeader('Sleep Goals', Icons.flag),
            _buildSleepGoalSlider(),
            const SizedBox(height: 16),

            // Data Management
            _buildSectionHeader('Data Management', Icons.storage),
            _buildDataManagementButtons(),
            const SizedBox(height: 24),

            // App Info
            _buildSectionHeader('About', Icons.info),
            _buildAppInfoCard(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSleepGoalSlider() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daily Sleep Goal',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_sleepGoalHours.toStringAsFixed(1)} hours',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Slider(
              value: _sleepGoalHours,
              min: 4.0,
              max: 12.0,
              divisions: 16,
              label: '${_sleepGoalHours.toStringAsFixed(1)} hours',
              onChanged: (value) {
                setState(() {
                  _sleepGoalHours = value;
                });
              },
              activeColor: Colors.blue,
              inactiveColor: Colors.grey.shade300,
            ),
            const SizedBox(height: 8),
            Text(
              'Adjust your target sleep duration per night',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataManagementButtons() {
    final sleepProvider = Provider.of<SleepProvider>(context, listen: false);

    return Column(
      children: [
        _buildDataButton(
          icon: Icons.delete_sweep,
          title: 'Clear All Data',
          subtitle: 'Remove all sleep records',
          color: Colors.red,
          onTap: () {
            _showClearDataDialog(sleepProvider);
          },
        ),
        const SizedBox(height: 12),
        _buildDataButton(
          icon: Icons.file_download,
          title: 'Export Data',
          subtitle: 'Copy sleep data as JSON',
          color: Colors.green,
          onTap: () {
            _exportData(sleepProvider);
          },
        ),
        const SizedBox(height: 12),
        _buildDataButton(
          icon: Icons.file_upload,
          title: 'Import Data',
          subtitle: 'Load sleep data from file',
          color: Colors.blue,
          onTap: () {
            _importData(sleepProvider);
          },
        ),
      ],
    );
  }

  Widget _buildDataButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.nightlight_round,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WeSleep',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Version 1.0.0',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            _buildInfoRow('Version', '1.0.0'),
            const SizedBox(height: 16),
            Center(
              child: Text(
                '© 2025 WeSleep. All rights reserved.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _showClearDataDialog(SleepProvider sleepProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'Are you sure you want to delete all sleep records? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await sleepProvider.clearAllSessions();
              Navigator.pop(context);
              _showSnackBar('All sleep data has been cleared');
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _exportData(SleepProvider sleepProvider) {
    final jsonStr = sleepProvider.exportSessionsAsJson();
    Clipboard.setData(ClipboardData(text: jsonStr));
    _showSnackBar(
      sleepProvider.hasData
          ? 'Data copied to clipboard (${sleepProvider.sessions.length} records)'
          : 'No data to export',
    );
  }

  void _importData(SleepProvider sleepProvider) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Data'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste JSON data here...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) {
                _showSnackBar('Please paste JSON data first');
                return;
              }
              try {
                final List<dynamic> list = json.decode(text);
                final sessions = list
                    .map((m) => SleepSession.fromMap(Map<String, dynamic>.from(m)))
                    .toList();
                await sleepProvider.importSessions(sessions);
                Navigator.pop(context);
                _showSnackBar('Imported ${sessions.length} records');
              } catch (e) {
                _showSnackBar('Invalid JSON format');
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}