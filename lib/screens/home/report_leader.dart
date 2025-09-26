import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'dart:typed_data';
import 'dart:convert'; // Required for JSON encoding/decoding
import 'package:http/http.dart' as http; // Required for making API calls

// A simple class to hold the parsed lab report data
// This data model makes it easy to organize the information extracted from the PDF.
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

void main() {
  runApp(const ReportReader());
}

// The root of the application.
class ReportReader extends StatelessWidget {
  const ReportReader({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lab Report Reader',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const LabReportScreen(title: 'Lab Report Reader'),
    );
  }
}

// The main screen of the application. It's a StatefulWidget because the UI
// will change based on user actions (e.g., loading, showing results).
class LabReportScreen extends StatefulWidget {
  const LabReportScreen({super.key, required this.title});
  final String title;

  @override
  State<LabReportScreen> createState() => _LabReportScreenState();
}

class _LabReportScreenState extends State<LabReportScreen> {
  // State variables to manage the UI
  String _statusText = 'Pick a PDF file to analyze.';
  List<LabResult> _labResults = [];
  bool _isLoading = false;
  String? _extractedText; // Store the full extracted text for the AI
  
  // New state for the chat interface
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, String>> _chatHistory = [];
  final String _apiKey = "AIzaSyCPlV7jyX9-dfF2kfzKKlzkIKHW__bmi4U"; // Placeholder for the API key

  // Function to pick a PDF file and start the extraction and parsing process
  Future<void> _pickAndParsePdf() async {
    // Set the loading state to update the UI
    setState(() {
      _isLoading = true;
      _statusText = 'Extracting text...';
      _labResults = [];
      _chatHistory.clear(); // Clear chat history for a new report
      _extractedText = null;
    });

    try {
      // Use file_picker to let the user select a PDF file.
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        final platformFile = result.files.first;
        final fileBytes = platformFile.bytes;

        if (fileBytes != null) {
          // Extract text from the PDF using a separate function
          String extractedText = await _extractPdfText(fileBytes);
          _extractedText = extractedText; // Store the full text
          // Parse the extracted text to find lab values
          _parseLabReportText(extractedText);
        }
      } else {
        // Handle the case where the user cancels the file picker.
        setState(() {
          _statusText = 'Picking a PDF was canceled.';
          _isLoading = false;
        });
      }
    } catch (e) {
      // Catch and display any errors that occur during the process.
      setState(() {
        _statusText = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  // Extracts all text from a PDF file using the syncfusion_flutter_pdf package.
  Future<String> _extractPdfText(Uint8List fileBytes) async {
    PdfDocument document = PdfDocument(inputBytes: fileBytes);
    PdfTextExtractor extractor = PdfTextExtractor(document);
    String text = extractor.extractText();
    document.dispose(); // Important: Dispose of the document to free up resources.
    return text;
  }

  // Parses the raw text to find lab report values using a list of regular expressions.
  void _parseLabReportText(String text) {
    if (text.isEmpty) {
      setState(() {
        _statusText = 'No text found in the PDF.';
        _isLoading = false;
      });
      return;
    }

    List<LabResult> results = [];
    
    // A list of different regex patterns to try. This makes the parser more robust.
    // We'll iterate through this list until we find a pattern that successfully
    // extracts data.
    final List<RegExp> regexPatterns = [
      // Pattern 1: Matches "Test Name Value (Ref Range) Units"
      // Example: Glucose 85 (70 - 99) mg/dL
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+\(([^)]+)\)\s+([a-zA-Z\/]+)', caseSensitive: false, multiLine: true),
      
      // Pattern 2: Matches "Test Name Value Units Ref Range"
      // Example: HbA1c 6.5 % 4.0 - 6.0
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+([a-zA-Z\/%]+)\s+([\d\.\s-]+)', caseSensitive: false, multiLine: true),

      // Pattern 3: Matches "Test Name Result Reference Range Units" (with no parentheses)
      // Example: WBC 5.2 4.0-11.0 K/uL
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+([\d\.\s-]+)\s+([a-zA-Z\/]+)', caseSensitive: false, multiLine: true),

      // Pattern 4: A more general pattern for test name, result, and reference range.
      // This is a good fallback for many formats.
      RegExp(r'([a-zA-Z\s]+)\s+([\d\.]+)\s+([^\s]+)', caseSensitive: false, multiLine: true),
    ];

    // Find all matches using the most appropriate regex pattern.
    for (var regex in regexPatterns) {
      for (var match in regex.allMatches(text)) {
        // Ensure the match has enough groups to be a valid lab result.
        // We'll handle the different group counts for each pattern.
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
          // This pattern has no units group, so we'll leave that field empty.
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
        // If we find results with one pattern, we can stop and use those.
        break;
      }
    }

    // Update the UI with the parsed results or a status message.
    setState(() {
      _labResults = results;
      if (results.isEmpty) {
        _statusText = 'Could not find a recognized lab report format.';
      } else {
        _statusText = 'Successfully parsed ${results.length} lab values.';
      }
      _isLoading = false;
    });
  }

  // New function to send a query to the Gemini API
  Future<void> _askGemini(String question) async {
    if (_extractedText == null || question.trim().isEmpty) return;

    // Add user question to chat history
    setState(() {
      _chatHistory.add({'role': 'user', 'text': question});
      _questionController.clear();
      _isLoading = true;
    });

    final prompt = "I have a lab report with the following text:\n\n"
        "```\n$_extractedText\n```\n\n"
        "Based on this report, please answer the following question: $question";

    // API endpoint for Gemini
    const apiUrl = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-05-20:generateContent?key=";

    // Use a try-catch block for more robust error handling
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

      // Check the HTTP status code
      if (response.statusCode != 200) {
        setState(() {
          _chatHistory.add({'role': 'ai', 'text': "API Error: Status Code ${response.statusCode}\nResponse: ${response.body}"});
          _isLoading = false;
        });
        return;
      }

      final responseBody = jsonDecode(response.body);
      String geminiResponse = "Error: Could not get a response from the AI.";

      if (responseBody['candidates'] != null &&
          responseBody['candidates'][0]['content'] != null &&
          responseBody['candidates'][0]['content']['parts'] != null) {
        geminiResponse = responseBody['candidates'][0]['content']['parts'][0]['text'];
      }
      
      // Add AI response to chat history
      setState(() {
        _chatHistory.add({'role': 'ai', 'text': geminiResponse});
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _chatHistory.add({'role': 'ai', 'text': "Error communicating with the AI. Check your internet connection or API key. Error details: $e"});
        _isLoading = false;
      });
    }
  }

  // Builds a card widget to display a single lab result.
  Widget _buildLabResultCard(LabResult result) {
    bool isAbnormal = false;
    // Simple check to determine if the result is outside the reference range.
    // This is a basic implementation and could be made more sophisticated.
    // Note: This logic assumes the reference range is a simple hyphenated range like "70-99".
    // A more robust solution would need to handle ranges with different formats or
    // "less than" / "greater than" symbols.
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
    
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      // Highlight the card with a different color if the result is abnormal.
      color: isAbnormal ? Colors.red.shade100 : Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.testName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text('Result: ${result.result} ${result.units}', style: TextStyle(
              color: isAbnormal ? Colors.red.shade900 : Colors.black87,
              fontWeight: isAbnormal ? FontWeight.bold : FontWeight.normal
            )),
            Text('Ref. Range: ${result.referenceRange}'),
            if (isAbnormal)
              const Text('Abnormal', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // Widget to build a chat bubble
  Widget _buildChatBubble(String role, String text) {
    bool isUser = role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: isUser ? Colors.teal.shade100 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _pickAndParsePdf,
              icon: const Icon(Icons.upload_file),
              label: Text(_isLoading ? 'Processing...' : 'Upload Lab Report'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _labResults.isEmpty
                    ? Center(child: Text(_statusText))
                    : Column(
                      children: [
                        // Display the parsed lab results at the top
                        Expanded(
                          flex: 1,
                          child: ListView.builder(
                            itemCount: _labResults.length,
                            itemBuilder: (context, index) {
                              return _buildLabResultCard(_labResults[index]);
                            },
                          ),
                        ),
                        const Divider(),
                        // Chat interface for AI questions
                        Expanded(
                          flex: 1,
                          child: Column(
                            children: [
                              Expanded(
                                child: ListView.builder(
                                  itemCount: _chatHistory.length,
                                  itemBuilder: (context, index) {
                                    final message = _chatHistory[index];
                                    return _buildChatBubble(message['role']!, message['text']!);
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _questionController,
                                        decoration: InputDecoration(
                                          hintText: 'Ask a question about the report...',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(25.0),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.send, color: Colors.teal),
                                      onPressed: () => _askGemini(_questionController.text),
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
        ],
      ),
    );
  }
}
