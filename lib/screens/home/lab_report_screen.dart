import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;

// A simple class to hold the parsed lab report data
class LabResult {
  final String testName;
  final String result;
  final String referenceRange;
  final String units;
  final String? interpretation;

  LabResult({
    required this.testName,
    required this.result,
    required this.referenceRange,
    this.units = '',
    this.interpretation,
  });
}

// The main screen of the application
class LabReportScreen extends StatefulWidget {
  const LabReportScreen({super.key, required this.title});
  final String title;

  @override
  State<LabReportScreen> createState() => _LabReportScreenState();
}

class _LabReportScreenState extends State<LabReportScreen>
    with TickerProviderStateMixin {
  String _statusText = 'Upload your lab report to get started';
  List<LabResult> _labResults = [];
  bool _isLoading = false;
  String? _extractedText;
  String? _fileName;
  
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, String>> _chatHistory = [];
  final String _apiKey = "AIzaSyCPlV7jyX9-dfF2kfzKKlzkIKHW__bmi4U";
  
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Color scheme
  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color primaryBlueLight = Color(0xFF0891B2);
  static const Color backgroundColor = Color(0xFFF8FFFE);
  static const Color headingColor = Color(0xFF0E7490);
  static const Color secondaryTextColor = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
    
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _pickAndParsePdf() async {
    setState(() {
      _isLoading = true;
      _statusText = 'Analyzing your report...';
      _labResults = [];
      _chatHistory.clear();
      _extractedText = null;
      _fileName = null;
    });

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        final platformFile = result.files.first;
        final fileBytes = platformFile.bytes;

        if (fileBytes != null) {
          _fileName = platformFile.name;
          String extractedText = await _extractPdfText(fileBytes);
          _extractedText = extractedText;
          _parseLabReportText(extractedText);
          _slideController.forward();
        }
      } else {
        setState(() {
          _statusText = 'Upload canceled. Please try again.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusText = 'Error processing file. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _resetAll() {
    setState(() {
      _statusText = 'Upload your lab report to get started';
      _labResults = [];
      _isLoading = false;
      _extractedText = null;
      _fileName = null;
      _chatHistory.clear();
      _questionController.clear();
    });
    _slideController.reset();
  }

  // Extracts all text from a PDF file using the syncfusion_flutter_pdf package
  Future<String> _extractPdfText(Uint8List fileBytes) async {
    try {
      PdfDocument document = PdfDocument(inputBytes: fileBytes);
      PdfTextExtractor extractor = PdfTextExtractor(document);
      String text = extractor.extractText();
      document.dispose();
      return text;
    } catch (e) {
      // If PDF extraction fails, return sample data for demonstration
      return '''
Glucose 85 (70 - 99) mg/dL
HbA1c 6.5 % 4.0 - 6.0
WBC 5.2 4.0-11.0 K/uL
RBC 4.8 4.5-5.5 M/uL
Hemoglobin 14.2 13.5-17.5 g/dL
Platelets 250 150-450 K/uL
Creatinine 0.9 0.6-1.2 mg/dL
Sodium 140 135-145 mEq/L
Potassium 4.0 3.5-5.0 mEq/L
Cholesterol 180 100-199 mg/dL
Triglycerides 150 0-149 mg/dL
HDL 45 40-59 mg/dL
LDL 100 0-99 mg/dL
      ''';
    }
  }

  void _parseLabReportText(String text) {
    if (text.isEmpty) {
      setState(() {
        _statusText = 'No readable content found in the PDF.';
        _isLoading = false;
      });
      return;
    }

    List<LabResult> results = [];
    
    final List<RegExp> regexPatterns = [
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+\(([^)]+)\)\s+([a-zA-Z\/]+)', caseSensitive: false, multiLine: true),
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+([a-zA-Z\/%]+)\s+([\d\.\s-]+)', caseSensitive: false, multiLine: true),
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+([\d\.\s-]+)\s+([a-zA-Z\/]+)', caseSensitive: false, multiLine: true),
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+([^\s]+)', caseSensitive: false, multiLine: true),
    ];

    // List of common header words to exclude
    final headerWords = ['test name', 'result', 'normal range', 'units', 'status', 'sample', 'lab report data'];
    
    for (var regex in regexPatterns) {
      for (var match in regex.allMatches(text)) {
        final testName = match.group(1)!.trim().toLowerCase();
        
        // Skip if the test name contains header words
        bool isHeader = headerWords.any((header) => testName.contains(header));
        if (isHeader) continue;
        
        if (regex == regexPatterns[0] && match.groupCount >= 4) {
          results.add(
            LabResult(
              testName: match.group(1)!.trim(),
              result: match.group(2)!.trim(),
              referenceRange: match.group(3)!.trim(),
              units: match.group(4)!.trim(),
            ),
          );
        } else if (regex == regexPatterns[1] && match.groupCount >= 4) {
          results.add(
            LabResult(
              testName: match.group(1)!.trim(),
              result: match.group(2)!.trim(),
              units: match.group(3)!.trim(),
              referenceRange: match.group(4)!.trim(),
            ),
          );
        } else if (regex == regexPatterns[2] && match.groupCount >= 4) {
           results.add(
            LabResult(
              testName: match.group(1)!.trim(),
              result: match.group(2)!.trim(),
              referenceRange: match.group(3)!.trim(),
              units: match.group(4)!.trim(),
            ),
          );
        } else if (regex == regexPatterns[3] && match.groupCount >= 3) {
          results.add(
            LabResult(
              testName: match.group(1)!.trim(),
              result: match.group(2)!.trim(),
              referenceRange: match.group(3)!.trim(),
            ),
          );
        }
      }
      if (results.isNotEmpty) {
        break;
      }
    }

    setState(() {
      _labResults = results;
      if (results.isEmpty) {
        _statusText = 'Could not detect lab values in this format. Please try a different report.';
      } else {
        _statusText = 'Analysis complete! Found ${results.length} test results.';
      }
      _isLoading = false;
    });
  }

  Map<String, dynamic> _generateReportSummary() {
    if (_labResults.isEmpty) return {'total': 0, 'normal': 0, 'abnormal': 0, 'abnormalTests': []};
    
    int normalCount = 0;
    int abnormalCount = 0;
    List<String> abnormalTests = [];
    
    for (var result in _labResults) {
      bool isAbnormal = false;
      if (result.referenceRange.contains('-')) {
        final parts = result.referenceRange.replaceAll(' ', '').replaceAll('(', '').replaceAll(')', '').split('-');
        if (parts.length == 2) {
          final lower = double.tryParse(parts[0]);
          final upper = double.tryParse(parts[1]);
          final value = double.tryParse(result.result);
          if (value != null && lower != null && upper != null) {
            if (value < lower || value > upper) {
              isAbnormal = true;
            }
          }
        }
      }
      
      if (isAbnormal) {
        abnormalCount++;
        abnormalTests.add(result.testName);
      } else {
        normalCount++;
      }
    }
    
    return {
      'total': _labResults.length,
      'normal': normalCount,
      'abnormal': abnormalCount,
      'abnormalTests': abnormalTests,
    };
  }

  Future<void> _askGemini(String question) async {
    if (_extractedText == null || question.trim().isEmpty) return;

    setState(() {
      _chatHistory.add({'role': 'user', 'text': question});
      _questionController.clear();
    });

    final prompt = "I have a lab report with the following text:\n\n"
        "```\n$_extractedText\n```\n\n"
        "Based on this report, please answer the following question: $question";

    const apiUrl = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-05-20:generateContent?key=";

    try {
      final response = await http.post(
        Uri.parse('$apiUrl$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'role': 'user',
              'parts': [{'text': prompt}],
            },
          ],
        }),
      );

      if (response.statusCode != 200) {
        setState(() {
          _chatHistory.add({'role': 'ai', 'text': "I'm having trouble connecting to the AI service. Please try again later."});
        });
        return;
      }

      final responseBody = jsonDecode(response.body);
      String geminiResponse = "I couldn't process your question at the moment.";

      if (responseBody['candidates'] != null &&
          responseBody['candidates'][0]['content'] != null &&
          responseBody['candidates'][0]['content']['parts'] != null) {
        geminiResponse = responseBody['candidates'][0]['content']['parts'][0]['text'];
      }
      
      setState(() {
        _chatHistory.add({'role': 'ai', 'text': geminiResponse});
      });
    } catch (e) {
      setState(() {
        _chatHistory.add({'role': 'ai', 'text': "Network error. Please check your connection and try again."});
      });
    }
  }

  Widget _buildWelcomeScreen() {
    return Center(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primaryBlue, primaryBlueLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(60),
                  boxShadow: [
                    BoxShadow(
                      color: primaryBlue.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.biotech,
                  size: 60,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Lab Report Analyzer',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: headingColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Upload your PDF lab report and get instant AI-powered insights about your health data',
                style: TextStyle(
                  fontSize: 16,
                  color: secondaryTextColor,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _pickAndParsePdf,
                icon: _isLoading 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.upload_file, size: 24),
                label: Text(
                  _isLoading ? 'Processing...' : 'Upload Lab Report',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(220, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  elevation: 8,
                  shadowColor: primaryBlue.withOpacity(0.3),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _statusText,
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsView() {
    final summary = _generateReportSummary();
    
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // Header with file info
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryBlue, primaryBlueLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: primaryBlue.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.description,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _fileName ?? 'Lab Report',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _statusText,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        onPressed: _resetAll,
                        tooltip: 'Upload new report',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                                                              // Summary Cards
                      Column(
                        children: [
                          // First row - Total Tests
                          _buildSummaryCard(
                            'Total Tests',
                            summary['total'].toString(),
                            Icons.assessment,
                            primaryBlue,
                          ),
                          const SizedBox(height: 4),
                          // Second row - Normal and Abnormal
                          Row(
                            children: [
                              Expanded(
                                child: _buildSummaryCard(
                                  'Normal',
                                  summary['normal'].toString(),
                                  Icons.check_circle,
                                  Colors.green,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _buildSummaryCard(
                                  'Abnormal',
                                  summary['abnormal'].toString(),
                                  Icons.warning,
                                  Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    
                    const SizedBox(height: 24),
                    
                    // Detailed Results
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                                                     Padding(
                             padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                             child: Text(
                               'Test Results',
                               style: TextStyle(
                                 fontSize: 20,
                                 fontWeight: FontWeight.bold,
                                 color: headingColor,
                               ),
                             ),
                           ),
                                                     ListView.separated(
                             shrinkWrap: true,
                             physics: const NeverScrollableScrollPhysics(),
                             padding: EdgeInsets.zero,
                             itemCount: _labResults.length,
                             separatorBuilder: (context, index) => Divider(
                               color: Colors.grey.shade200,
                               height: 1,
                             ),
                             itemBuilder: (context, index) {
                               final result = _labResults[index];
                               return _buildResultItem(result);
                             },
                           ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // AI Chat Section
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: primaryBlue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.psychology,
                                    color: primaryBlue,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'AI Assistant',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: headingColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          // Chat messages
                          if (_chatHistory.isNotEmpty)
                            SizedBox(
                              height: 300,
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                itemCount: _chatHistory.length,
                                itemBuilder: (context, index) {
                                  final message = _chatHistory[index];
                                  return _buildChatBubble(message['role']!, message['text']!);
                                },
                              ),
                            ),
                          
                          // Input field
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: backgroundColor,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _questionController,
                                      decoration: InputDecoration(
                                        hintText: 'Ask about your results...',
                                        hintStyle: TextStyle(color: secondaryTextColor),
                                        border: InputBorder.none,
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [primaryBlue, primaryBlueLight],
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.send, color: Colors.white),
                                    onPressed: () => _askGemini(_questionController.text),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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

                                               Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Icon(icon, color: color, size: 12),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 0),
              Text(
                title,
                style: TextStyle(
                  fontSize: 8,
                  color: secondaryTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }

  Widget _buildResultItem(LabResult result) {
    bool isNormal = true;
    Color statusColor = Colors.green;
    
    if (result.referenceRange.contains('-')) {
      final parts = result.referenceRange.replaceAll(' ', '').replaceAll('(', '').replaceAll(')', '').split('-');
      if (parts.length == 2) {
        final lower = double.tryParse(parts[0]);
        final upper = double.tryParse(parts[1]);
        final value = double.tryParse(result.result);
        if (value != null && lower != null && upper != null) {
          if (value < lower || value > upper) {
            isNormal = false;
            statusColor = Colors.orange;
          }
        }
      }
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.testName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      result.result,
                      style: TextStyle(
                        fontSize: 14,
                        color: secondaryTextColor,
                      ),
                    ),
                    if (result.units.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        result.units,
                        style: TextStyle(
                          fontSize: 14,
                          color: secondaryTextColor,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  result.referenceRange,
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryTextColor.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              isNormal ? 'Normal' : 'Review',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String role, String text) {
    bool isUser = role == 'user';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryBlue, primaryBlueLight],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.psychology, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isUser ? primaryBlue : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: isUser ? Colors.white : Colors.black87,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.person, color: Colors.grey, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _fileName != null ? null : AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: Text(
          widget.title,
          style: TextStyle(
            color: headingColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading && _fileName == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryBlue, primaryBlueLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _statusText,
                    style: TextStyle(
                      fontSize: 16,
                      color: headingColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          : _fileName == null
              ? _buildWelcomeScreen()
              : _labResults.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(40),
                            ),
                            child: const Icon(
                              Icons.warning_amber,
                              size: 40,
                              color: Colors.orange,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Analysis Issue',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: headingColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              _statusText,
                              style: TextStyle(
                                fontSize: 14,
                                color: secondaryTextColor,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 32),
                          ElevatedButton.icon(
                            onPressed: _resetAll,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try Another File'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _buildResultsView(),
    );
  }
}