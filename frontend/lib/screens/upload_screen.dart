import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/upload_provider.dart';
import '../providers/theme_provider.dart';
import 'products_screen.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  PlatformFile? _selectedFile;

  Future<void> _selectFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: kIsWeb, // Load bytes for web only
        withReadStream: !kIsWeb, // Stream for mobile/desktop
      );

      if (result != null) {
        setState(() {
          _selectedFile = result.files.single;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting file: $e')),
        );
      }
    }
  }

  Future<void> _uploadFile() async {
    if (_selectedFile == null) return;

    final uploadProvider = Provider.of<UploadProvider>(context, listen: false);
    await uploadProvider.uploadFile(_selectedFile!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload CSV'),
        actions: [
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode
                      ? Icons.light_mode
                      : Icons.dark_mode,
                ),
                tooltip: themeProvider.isDarkMode
                    ? 'Switch to Light Mode'
                    : 'Switch to Dark Mode',
                onPressed: () => themeProvider.toggleTheme(),
              );
            },
          ),
        ],
      ),
      body: Consumer<UploadProvider>(
        builder: (context, uploadProvider, child) {
          final upload = uploadProvider.currentUpload;

          // If upload is completed, navigate to products screen
          if (upload != null && upload.isCompleted && uploadProvider.isUploading == false) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                uploadProvider.reset();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const ProductsScreen()),
                );
              }
            });
          }

          return Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 100,
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 32),
                  
                  if (!uploadProvider.isUploading) ...[
                    Text(
                      'Upload CSV File',
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Select a CSV file with products to process',
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    
                    if (_selectedFile != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.insert_drive_file),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _selectedFile!.name,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  setState(() {
                                    _selectedFile = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    
                    ElevatedButton.icon(
                      onPressed: _selectedFile == null ? _selectFile : _uploadFile,
                      icon: Icon(_selectedFile == null ? Icons.folder_open : Icons.upload),
                      label: Text(_selectedFile == null ? 'Select File' : 'Upload'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                    ),
                    
                    if (_selectedFile != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _selectFile,
                        child: const Text('Choose Another File'),
                      ),
                    ],
                  ],
                  
                  if (uploadProvider.isUploading) ...[
                    Text(
                      'Processing File...',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    
                    if (upload != null) ...[
                      LinearProgressIndicator(
                        value: upload.progress,
                        minHeight: 8,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${upload.processedRows} of ${upload.totalRows} rows processed',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      Text(
                        '${(upload.progress * 100).toStringAsFixed(1)}%',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      
                      if (upload.failedRows > 0) ...[
                        const SizedBox(height: 16),
                        Text(
                          '${upload.failedRows} rows with errors',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.orange[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ] else ...[
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      const Text(
                        'Starting upload...',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                  
                  if (uploadProvider.error != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.red[50],
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red[700]),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                uploadProvider.error!,
                                style: TextStyle(color: Colors.red[700]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

