import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/analytics_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/upload_provider.dart';
import '../models/upload.dart';
import '../widgets/metric_card.dart';
import '../widgets/skeleton_loader.dart';
import 'products_screen.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoadingSample = false;
  double _uploadProgress = 0.0;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AnalyticsProvider>(context, listen: false).loadAnalytics();
    });
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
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
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Upload CSV',
            onPressed: _pickAndUploadFile,
          ),
          IconButton(
            icon: const Icon(Icons.list),
            tooltip: 'View Products',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProductsScreen()),
              );
              // Refresh analytics when returning
              if (mounted) {
                Provider.of<AnalyticsProvider>(context, listen: false).loadAnalytics();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<AnalyticsProvider>(context, listen: false).refresh();
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'clear') {
                _showClearDataDialog();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Clear All Data', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<AnalyticsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.analytics == null) {
            return _buildLoadingState();
          }

          if (provider.error != null) {
            return _buildErrorState(provider.error!, provider);
          }

          final analytics = provider.analytics;

          // Show onboarding if no products exist
          if (analytics == null || analytics.totalProducts == 0) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () => provider.loadAnalytics(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Metrics Cards
                          _buildMetricsGrid(analytics),
                          const SizedBox(height: 24),
                          
                          // Charts Section
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _buildPriceDistributionChart(analytics),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildExpirationChart(analytics),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          
                          // Quick Actions
                          _buildQuickActions(),
                        ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetricsGrid(analytics) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        return GridView.count(
          crossAxisCount: isWide ? 3 : 1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: isWide ? 2.5 : 3,
          children: [
            MetricCard(
              title: 'Total Products',
              value: NumberFormat('#,###').format(analytics.totalProducts),
              icon: Icons.inventory_2,
              color: Colors.blue,
            ),
            MetricCard(
              title: 'Total Uploads',
              value: analytics.totalUploads.toString(),
              icon: Icons.cloud_upload,
              color: Colors.green,
            ),
            MetricCard(
              title: 'Average Price',
              value: NumberFormat.currency(symbol: '\$', decimalDigits: 2)
                  .format(analytics.averagePrice),
              icon: Icons.attach_money,
              color: Colors.orange,
            ),
          ],
        );
      },
    );
  }

  Widget _buildPriceDistributionChart(analytics) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Price Distribution',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...analytics.priceDistribution.map<Widget>((item) {
              final maxPercentage = analytics.priceDistribution
                  .map((e) => e.percentage)
                  .reduce((a, b) => a > b ? a : b);
              final normalizedWidth = maxPercentage > 0 ? item.percentage / maxPercentage : 0.0;
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          item.range,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          '${item.count} (${item.percentage.toStringAsFixed(1)}%)',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: normalizedWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFa6cde9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms, delay: 300.ms).slideX(begin: -0.2, end: 0);
  }

  Widget _buildExpirationChart(analytics) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Expiring Soon',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 40),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${analytics.productsExpiringSoon} products',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Expiring in the next 30 days',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (analytics.productsExpiringSoon > 0)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.orange[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Review products list to take action',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms, delay: 300.ms).slideX(begin: 0.2, end: 0);
  }

  Widget _buildQuickActions() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _pickAndUploadFile,
              icon: const Icon(Icons.upload_file, size: 20),
              label: const Text('Upload CSV File'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(18),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProductsScreen(),
                  ),
                );
                // Refresh analytics when returning
                if (mounted) {
                  Provider.of<AnalyticsProvider>(context, listen: false).loadAnalytics();
                }
              },
              icon: const Icon(Icons.list_alt, size: 20),
              label: const Text('View All Products'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(18),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms, delay: 400.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.5,
            children: const [
              MetricCardSkeleton(),
              MetricCardSkeleton(),
              MetricCardSkeleton(),
              MetricCardSkeleton(),
            ],
          ),
          const SizedBox(height: 24),
          const ChartSkeleton(),
          const SizedBox(height: 24),
          const ChartSkeleton(),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error, AnalyticsProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text('Error: $error'),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => provider.loadAnalytics(),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Hero Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.2,
                  child: Image.asset('assets/images/favicon.png'),
                ),
              ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
              
              const SizedBox(height: 32),
              
              // Welcome Title
              Text(
                'Welcome to CSV Manager',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              
              const SizedBox(height: 16),
              
              // Description
              Text(
                'A powerful tool to upload, process, and manage your CSV files with ease',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
              ).animate().fadeIn(duration: 600.ms, delay: 300.ms),
              
              const SizedBox(height: 40),
              
              // Features
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 24,
                runSpacing: 16,
                children: [
                  _buildFeatureChip(Icons.upload_file, 'CSV Upload'),
                  _buildFeatureChip(Icons.filter_list, 'Smart Filtering'),
                  _buildFeatureChip(Icons.currency_exchange, '6 Currencies'),
                  _buildFeatureChip(Icons.edit, 'Edit Products'),
                  _buildFeatureChip(Icons.file_download, 'Export Data'),
                ].asMap().entries.map((entry) {
                  return entry.value.animate().fadeIn(
                    duration: 400.ms, 
                    delay: (400 + entry.key * 100).ms
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 48),
              
              // Action Buttons
              Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickAndUploadFile,
                      icon: const Icon(Icons.upload_file, size: 24),
                      label: const Text('Upload Your CSV File'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(20),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ).animate().fadeIn(duration: 600.ms, delay: 600.ms).slideY(begin: 0.3, end: 0),
                    
                    const SizedBox(height: 16),
                    
                    OutlinedButton.icon(
                      onPressed: _isLoadingSample ? null : _loadSampleData,
                      icon: _isLoadingSample
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.science, size: 24),
                      label: Text(_isLoadingSample ? 'Loading Sample...' : 'Try Sample Data'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.all(20),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ).animate().fadeIn(duration: 600.ms, delay: 700.ms).slideY(begin: 0.3, end: 0),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Sample Data Note
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'Sample includes the data.csv file for testing all features',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return; // User cancelled
      }

      final file = result.files.first;
      
      if (!mounted) return;

      // Reset upload progress
      setState(() {
        _uploadProgress = 0.0;
        _isUploading = true;
      });

      // Show progress dialog
      _showUploadProgressDialog();

      // Upload file with real progress callback
      final uploadId = await _apiService.uploadCsvWithProgress(file, (sent, total) {
        if (mounted) {
          setState(() {
            _uploadProgress = sent / total;
          });
        }
      });

      if (!mounted) return;

      // Change to processing mode and initialize provider with upload info
      setState(() {
        _isUploading = false;
      });

      // Initialize upload provider with basic info before polling
      final uploadProvider = Provider.of<UploadProvider>(context, listen: false);
      uploadProvider.updateCurrentUpload(
        Upload(
          id: uploadId,
          filename: file.name,
          status: 'processing',
          totalRows: 0, // Will be updated by polling
          processedRows: 0,
          failedRows: 0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // Now poll for processing progress
      await _pollUploadProgress(uploadId);

      if (!mounted) return;

      // Close progress dialog
      Navigator.of(context).pop();

      // Show success and refresh
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File processed successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Refresh analytics
      Provider.of<AnalyticsProvider>(context, listen: false).loadAnalytics();
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _isUploading = false;
      });
      
      // Close progress dialog if open
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showUploadProgressDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Consumer<UploadProvider>(
            builder: (context, provider, child) {
              return Text(_isUploading ? 'Uploading File' : 'Processing Data');
            },
          ),
          content: Consumer<UploadProvider>(
            builder: (context, provider, child) {
              // Upload Progress (HTTP Transfer)
              if (_isUploading) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_upload, size: 48, color: Colors.blue),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: _uploadProgress,
                      backgroundColor: Colors.grey[200],
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Uploading: ${(_uploadProgress * 100).toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Transferring file to server...',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                );
              }
              
              // Processing Progress
              final upload = provider.currentUpload;
              if (upload == null) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.data_usage, size: 48, color: Colors.green),
                    SizedBox(height: 16),
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Starting processing...'),
                  ],
                );
              }

              final progress = upload.totalRows > 0
                  ? (upload.processedRows / upload.totalRows * 100).toStringAsFixed(1)
                  : '0.0';

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.data_usage, size: 48, color: Colors.green),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: upload.totalRows > 0
                        ? upload.processedRows / upload.totalRows
                        : 0,
                    backgroundColor: Colors.grey[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Processing: $progress%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${NumberFormat('#,###').format(upload.processedRows)} / ${NumberFormat('#,###').format(upload.totalRows)} rows',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _pollUploadProgress(String uploadId) async {
    const maxPolls = 600; // 5 minutes max (600 * 300ms = 180s)
    int pollCount = 0;
    
    final uploadProvider = Provider.of<UploadProvider>(context, listen: false);
    
    while (pollCount < maxPolls) {
      // Fetch immediately on first iteration, then wait
      if (pollCount > 0) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
      
      if (!mounted) break;

      try {
        final upload = await _apiService.getUploadStatus(uploadId);
        
        // Update upload provider for the UI
        uploadProvider.updateCurrentUpload(upload);

        // Check if completed or failed
        if (upload.status == 'completed' || upload.status == 'failed') {
          break;
        }
        
        pollCount++;
      } catch (e) {
        print('Error polling upload status: $e');
        // Don't break on error, retry
        pollCount++;
      }
    }
  }

  Future<void> _loadSampleData() async {
    setState(() {
      _isLoadingSample = true;
    });

    try {
      await _apiService.uploadSampleCsv();
      
      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sample data is being loaded...'),
          backgroundColor: Colors.green,
        ),
      );

      // Wait a bit and refresh analytics
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) {
        Provider.of<AnalyticsProvider>(context, listen: false).loadAnalytics();
      }
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading sample: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSample = false;
        });
      }
    }
  }

  Future<void> _showClearDataDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data?'),
        content: const Text(
          'This will permanently delete all uploads, products, and analytics data. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _clearAllData();
    }
  }

  Future<void> _clearAllData() async {
    try {
      await _apiService.clearAllData();
      
      if (!mounted) return;

      // Refresh analytics
      Provider.of<AnalyticsProvider>(context, listen: false).loadAnalytics();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All data cleared successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error clearing data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

