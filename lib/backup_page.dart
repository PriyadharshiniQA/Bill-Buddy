import 'dart:io';

import 'package:billbuddy/Service/database_backup_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final DatabaseBackupService _backupService = DatabaseBackupService();

  List<File> backupFiles = [];

  bool isLoading = true;
  bool isCreatingBackup = false;

  @override
  void initState() {
    super.initState();
    loadBackupFiles();
  }

  // Load existing backup files
  Future<void> loadBackupFiles() async {
    try {
      final files = await _backupService.getBackupFiles();

      if (!mounted) return;

      setState(() {
        backupFiles = files;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Unable to load backups: $e');
    }
  }

  // Create new backup
  Future<void> createBackup() async {
    if (isCreatingBackup) return;

    setState(() {
      isCreatingBackup = true;
    });

    try {
      final backupFile = await _backupService.createLocalBackup();

      await loadBackupFiles();

      if (!mounted) return;

      showMessage(
        'Backup created successfully!\n${backupFile.path}',
      );
    } catch (e) {
      if (!mounted) return;

      showMessage('Backup failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          isCreatingBackup = false;
        });
      }
    }
  }

  // Show message
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // Format file size
  String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
  }

  // Format backup date
  String formatBackupDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 234, 234, 234),

      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 234, 234, 234),
        title: Text(
          'Database Backup',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Backup information
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.backup,
                          color: Colors.indigo,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Local Database Backup',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'Create a copy of your BillBuddy database '
                      'and save it in your Windows Documents folder.',
                      style: GoogleFonts.poppins(fontSize: 13),
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: ElevatedButton.icon(
                        onPressed:
                            isCreatingBackup ? null : createBackup,

                        icon: isCreatingBackup
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.backup),

                        label: Text(
                          isCreatingBackup
                              ? 'Creating Backup...'
                              : 'Backup Now',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Backup history heading
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Backup History',
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                IconButton(
                  onPressed: loadBackupFiles,
                  icon: const Icon(
                    Icons.refresh,
                    color: Colors.indigo,
                  ),
                  tooltip: 'Refresh',
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Backup history list
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : backupFiles.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.folder_open,
                                size: 55,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No backups available',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Click Backup Now to create your first backup.',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: backupFiles.length,
                          itemBuilder: (context, index) {
                            final file = backupFiles[index];

                            final fileName = p.basename(file.path);

                            final fileSize =
                                file.lengthSync();

                            final modifiedDate =
                                file.lastModifiedSync();

                            return Card(
                              margin: const EdgeInsets.only(
                                bottom: 10,
                              ),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor:
                                      Color(0xFFE8EAF6),
                                  child: Icon(
                                    Icons.storage,
                                    color: Colors.indigo,
                                  ),
                                ),

                                title: Text(
                                  fileName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),

                                subtitle: Text(
                                  '${formatBackupDate(modifiedDate)}\n'
                                  '${formatFileSize(fileSize)}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: Colors.grey[700],
                                  ),
                                ),

                                isThreeLine: true,

                                trailing: const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}