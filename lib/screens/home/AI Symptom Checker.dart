import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  runApp(SymptomCheckerApp());
}

class SymptomCheckerApp extends StatelessWidget {
  const SymptomCheckerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Health Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'SF Pro Display',
        scaffoldBackgroundColor: Colors.white,
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF0E7490)),
          bodyMedium: TextStyle(color: Color(0xFF64748B)),
        ),
      ),
      home: SymptomChatBot(),
    );
  }
}

class SymptomChatBot extends StatefulWidget {
  const SymptomChatBot({super.key});

  @override
  _SymptomChatBotState createState() => _SymptomChatBotState();
}

class _SymptomChatBotState extends State<SymptomChatBot> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  
  List<Map<String, dynamic>> messages = [];
  late AnimationController _animationController;
  late AnimationController _typingAnimationController;
  late AnimationController _backgroundAnimationController;
  late AnimationController _pulseAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _backgroundAnimation;
  late Animation<double> _pulseAnimation;
  
  int step = 0;
  String userName = '', age = '', gender = '', symptoms = '', medicine = '';
  bool isAskingMedicine = false;
  bool isLoading = false;
  bool showTypingIndicator = false;
  
  // Profile image variables
  String? userPhotoURL;
  String userInitials = 'U';

  // Replace with your actual Groq API key
  final String groqApiKey = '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';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    
    _typingAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    )..repeat();
    
    _backgroundAnimationController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 20),
    )..repeat();
    
    _pulseAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutQuart)
    );
    
    _slideAnimation = Tween<double>(begin: 100.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut)
    );
    
    _backgroundAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _backgroundAnimationController, curve: Curves.linear)
    );
    
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseAnimationController, curve: Curves.easeInOut)
    );
    
    // Start background animations immediately
    
    // Load user profile image
    _loadUserProfile();
    _backgroundAnimationController.forward();
    _pulseAnimationController.forward();
    
    // Add greeting message after 2 seconds with animation
    Future.delayed(Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          messages.add({
            "sender": "bot", 
            "text": "Hello! 👋 I'm Dr. AI, your personal health assistant powered by advanced AI.\n\nI'm here to help analyze your symptoms and provide comprehensive medical guidance. Let's start with getting to know you better.\n\nWhat's your name?",
            "type": "greeting",
            "timestamp": DateTime.now()
          });
        });
        
        // Start the message animation
        _animationController.forward();
        
        // Auto focus on text field after message appears
        Future.delayed(Duration(milliseconds: 1200), () {
          if (mounted) {
            _focusNode.requestFocus();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _typingAnimationController.dispose();
    _backgroundAnimationController.dispose();
    _pulseAnimationController.dispose();
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void handleUserInput(String input) async {
    if (input.trim().isEmpty || isLoading) return;

    // Haptic feedback
    HapticFeedback.lightImpact();

    // Clear the text field immediately
    _controller.clear();

    setState(() {
      messages.add({
        "sender": "user", 
        "text": input,
        "type": "normal",
        "timestamp": DateTime.now()
      });
    });

    _scrollToBottom();
    
    // Show typing indicator
    _showTypingIndicator();

    if (step == 0) {
      userName = input;
      await _delayedResponse("Hello $userName! 🌟 It's wonderful to meet you. To provide you with the most accurate health assessment, I need to know your age.\n\nHow old are you?", "question");
    } else if (step == 1) {
      age = input;
      await _delayedResponse("Thank you! Now, what's your gender? This helps me provide more personalized health insights.\n\n(Male/Female/Other)", "question");
    } else if (step == 2) {
      gender = input;
      await _delayedResponse("Perfect! Now for the most important part - please describe your symptoms in detail.\n\nBe as specific as possible (e.g., 'fever since 2 days, severe headache, body pain, nausea'). Include:\n• When symptoms started\n• Severity level (1-10)\n• Any patterns you've noticed", "question");
    } else if (step == 3) {
      symptoms = input;
      await _delayedResponse("Thank you for the detailed information. Are you currently taking any medication or supplements?\n\n(Yes/No)", "question");
    } else if (step == 4) {
      if (input.toLowerCase().contains("yes")) {
        isAskingMedicine = true;
        await _delayedResponse("Please provide the names and dosages of all medications and supplements you're currently taking:\n\n(Include timing and frequency if possible)", "question");
      } else {
        isAskingMedicine = false;
        await getAIResponse();
      }
    } else if (isAskingMedicine && step == 5) {
      medicine = input;
      await getAIResponse();
    }

    step++;
    
    // Keep focus on text field
    Future.delayed(Duration(milliseconds: 100), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  void _showTypingIndicator() {
    setState(() {
      showTypingIndicator = true;
    });
  }

  void _hideTypingIndicator() {
    setState(() {
      showTypingIndicator = false;
    });
  }

  Future<void> _delayedResponse(String question, String type) async {
    // Simulate thinking time with realistic delay
    await Future.delayed(Duration(milliseconds: 1200 + (question.length * 15)));
    
    _hideTypingIndicator();
    
    setState(() {
      messages.add({
        "sender": "bot", 
        "text": question,
        "type": type,
        "timestamp": DateTime.now()
      });
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }
   
   // Load user profile image
   Future<void> _loadUserProfile() async {
     try {
       final user = FirebaseAuth.instance.currentUser;
       if (user != null) {
         // Check Firebase Auth for photo URL
         if (user.photoURL != null && user.photoURL!.isNotEmpty) {
           setState(() {
             userPhotoURL = user.photoURL;
           });
         } else {
           // Check Firestore for photo URL
           final userDoc = await FirebaseFirestore.instance
               .collection('users')
               .doc(user.uid)
               .get();
           
           if (userDoc.exists) {
             final data = userDoc.data();
             if (data != null && data['photoURL'] != null && data['photoURL'].isNotEmpty) {
               setState(() {
                 userPhotoURL = data['photoURL'] as String;
               });
             }
           }
         }
         
         // Set user initials
         if (user.displayName != null && user.displayName!.isNotEmpty) {
           setState(() {
             userInitials = user.displayName![0].toUpperCase();
           });
         } else if (user.email != null && user.email!.isNotEmpty) {
           setState(() {
             userInitials = user.email!.split('@')[0][0].toUpperCase();
           });
         }
       }
     } catch (e) {
       print('Error loading user profile: $e');
     }
   }
   
   // Build user profile image
   Widget _buildUserProfileImage() {
     if (userPhotoURL != null && userPhotoURL!.isNotEmpty) {
       return Container(
         width: 36,
         height: 36,
         decoration: BoxDecoration(
           shape: BoxShape.circle,
           border: Border.all(color: Colors.white, width: 2),
           boxShadow: [
             BoxShadow(
               color: Colors.black.withOpacity(0.2),
               blurRadius: 8,
               offset: const Offset(0, 2),
             ),
           ],
         ),
         child: ClipOval(
           child: Image.network(
             userPhotoURL!,
             fit: BoxFit.cover,
             errorBuilder: (context, error, stackTrace) {
               return _buildUserInitialsAvatar();
             },
           ),
         ),
       );
     } else {
       return _buildUserInitialsAvatar();
     }
   }
   
   // Build user initials avatar
   Widget _buildUserInitialsAvatar() {
     return Container(
       width: 36,
       height: 36,
       decoration: BoxDecoration(
         shape: BoxShape.circle,
         gradient: LinearGradient(
           begin: Alignment.topLeft,
           end: Alignment.bottomRight,
           colors: [Color(0xFF0B7285), Color(0xFF0891B2)],
         ),
         border: Border.all(color: Colors.white, width: 2),
         boxShadow: [
           BoxShadow(
             color: Colors.black.withOpacity(0.2),
             blurRadius: 8,
             offset: const Offset(0, 2),
           ),
         ],
       ),
       child: Center(
         child: Text(
           userInitials,
           style: TextStyle(
             fontSize: 14,
             fontWeight: FontWeight.bold,
             color: Colors.white,
           ),
         ),
       ),
     );
   }
   
   // Build AI profile image
   Widget _buildAIProfileImage() {
     return Container(
       width: 36,
       height: 36,
       decoration: BoxDecoration(
         shape: BoxShape.circle,
         gradient: LinearGradient(
           begin: Alignment.topLeft,
           end: Alignment.bottomRight,
           colors: [Color(0xFF0B7285), Color(0xFF0891B2)],
         ),
         border: Border.all(color: Colors.white, width: 2),
         boxShadow: [
           BoxShadow(
             color: Colors.black.withOpacity(0.2),
             blurRadius: 8,
             offset: const Offset(0, 2),
           ),
         ],
       ),
       child: Center(
         child: Icon(
           Icons.psychology,
           color: Colors.white,
           size: 18,
         ),
       ),
     );
   }

  Future<void> getAIResponse() async {
    setState(() {
      isLoading = true;
    });
    
    _showTypingIndicator();
    HapticFeedback.mediumImpact();

    final prompt = '''
You are Dr. AI, an advanced medical AI assistant with extensive knowledge in healthcare. Based on the following patient information, provide a comprehensive medical assessment:

Patient Information:
- Name: $userName
- Age: $age years old
- Gender: $gender
- Symptoms: $symptoms
- Current Medicine: ${medicine.isNotEmpty ? medicine : "None"}

Please provide your response in this exact format with clear sections:

**🔍 POSSIBLE CONDITIONS**
List 2-3 most likely conditions that match these symptoms with detailed explanations and probability indicators.

**⚠️ IMMEDIATE PRECAUTIONS**
Provide 5-6 important precautions to take right now:
• [Precaution 1 with detailed explanation]
• [Precaution 2 with detailed explanation]
• [Precaution 3 with detailed explanation]
• [Precaution 4 with detailed explanation]
• [Precaution 5 with detailed explanation]
• [Precaution 6 with detailed explanation]

**💊 MEDICINE RECOMMENDATIONS**
${medicine.isNotEmpty ? 
  'Analysis of current medicine and additional recommendations with interaction warnings:' : 
  'Recommended over-the-counter medicines with specific dosage, timing, and duration:'}

Provide specific medicine names (generic and brand), exact dosages, frequency, and duration. Include contraindications and side effects to watch for.

**🏥 WHEN TO SEEK IMMEDIATE MEDICAL ATTENTION**
List specific red flag symptoms and warning signs that require immediate emergency care with clear action steps.

**📋 RECOVERY TIMELINE & WELLNESS TIPS**
Expected recovery timeline with stage-by-stage breakdown and evidence-based tips for faster healing including diet, rest, and lifestyle modifications.

**🔄 FOLLOW-UP RECOMMENDATIONS**
Detailed follow-up schedule, what symptoms to monitor, when to reassess, and progression indicators.

**📊 SEVERITY ASSESSMENT**
Rate the condition severity (Low/Moderate/High) with clear justification.

IMPORTANT: Emphasize this is for informational purposes only and provide specific guidance on when professional medical consultation is essential.
''';

    final uri = Uri.parse("https://api.groq.com/openai/v1/chat/completions");
    final headers = {
      "Authorization": "Bearer $groqApiKey",
      "Content-Type": "application/json"
    };

    final body = jsonEncode({
      "model": "llama-3.3-70b-versatile",
      "messages": [
        {
          "role": "system",
          "content": "You are Dr. AI, a highly advanced medical AI assistant with expertise in clinical diagnosis and healthcare guidance. Provide detailed, well-structured medical assessments while emphasizing the importance of professional medical consultation. Always include specific medicine recommendations with exact dosages, contraindications, and safety warnings when appropriate. Format responses with clear sections, detailed explanations, and evidence-based medical advice."
        },
        {"role": "user", "content": prompt}
      ],
      "max_tokens": 2000,
      "temperature": 0.7
    });

    try {
      // Simulate processing time for better UX
      await Future.delayed(Duration(seconds: 3));
      
      final response = await http.post(uri, headers: headers, body: body);

      _hideTypingIndicator();
      
      setState(() {
        isLoading = false;
      });

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final aiResponse = decoded['choices'][0]['message']['content'];
        
        setState(() {
          messages.add({
            "sender": "bot", 
            "text": aiResponse,
            "type": "medical_response",
            "timestamp": DateTime.now()
          });
        });
        
        // Add comprehensive follow-up message after delay
        Future.delayed(Duration(milliseconds: 800), () {
          setState(() {
            messages.add({
              "sender": "bot", 
              "text": "⚠️ **IMPORTANT MEDICAL DISCLAIMER**\n\nThis comprehensive assessment is generated by AI for informational and educational purposes only. It should never replace professional medical advice, diagnosis, or treatment from qualified healthcare providers.\n\n🏥 **WHEN TO SEE A DOCTOR:**\n• If symptoms worsen or persist\n• For proper diagnosis and treatment plan\n• Before starting any new medications\n• If you have concerns about your health\n\n✨ **NEED ANOTHER CONSULTATION?**\nType 'restart' to begin a new health assessment session.\n\n💡 **HEALTH TIP:** Keep a symptom diary and share this AI assessment with your healthcare provider during your next visit. This information can help them understand your condition better.\n\n🔒 **PRIVACY:** Your health information is kept confidential and secure.",
              "type": "disclaimer",
              "timestamp": DateTime.now()
            });
          });
          _scrollToBottom();
        });
        
        // Success haptic feedback
        HapticFeedback.mediumImpact();
      } else {
        final errorBody = json.decode(response.body);
        setState(() {
          messages.add({
            "sender": "bot", 
            "text": "❌ **SERVICE TEMPORARILY UNAVAILABLE**\n\n${errorBody['error']['message'] ?? 'Our AI health service is experiencing high demand. Please try again in a few moments.'}\n\n🔄 **QUICK SOLUTIONS:**\n• Check your internet connection\n• Try restarting the consultation\n• Contact support if the issue persists\n\n💡 Type 'restart' to begin a new consultation session.",
            "type": "error",
            "timestamp": DateTime.now()
          });
        });
        HapticFeedback.heavyImpact();
      }
    } catch (e) {
      _hideTypingIndicator();
      setState(() {
        isLoading = false;
        messages.add({
          "sender": "bot", 
          "text": "🌐 **CONNECTION ERROR**\n\nUnable to connect to our AI health servers. This could be due to:\n\n• Network connectivity issues\n• Server maintenance\n• High traffic volume\n\n🛠️ **TROUBLESHOOTING:**\n• Check your internet connection\n• Try again in a few minutes\n• Ensure you have stable WiFi or mobile data\n\n🔄 Type 'restart' to begin a new consultation when your connection is stable.",
          "type": "error",
          "timestamp": DateTime.now()
        });
      });
      HapticFeedback.heavyImpact();
    }
    _scrollToBottom();
  }

  void resetChat() {
    HapticFeedback.mediumImpact();
    
    setState(() {
      messages.clear();
      step = 0;
      userName = '';
      age = '';
      gender = '';
      symptoms = '';
      medicine = '';
      isAskingMedicine = false;
      isLoading = false;
      showTypingIndicator = false;
      
      messages.add({
        "sender": "bot", 
        "text": "Hello! 👋 I'm Dr. AI, your personal health assistant powered by advanced AI.\n\nI'm here to help analyze your symptoms and provide comprehensive medical guidance. Let's start with getting to know you better.\n\nWhat's your name?",
        "type": "greeting",
        "timestamp": DateTime.now()
      });
    });
    
    _animationController.reset();
    _animationController.forward();
    
    // Auto focus after reset
    Future.delayed(Duration(milliseconds: 800), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  Widget _buildAnimatedBackground() {
    return Container(
      color: Colors.white,
    );
  }

  Widget _buildMessage(Map<String, dynamic> message, int index) {
    final isUser = message['sender'] == 'user';
    final messageType = message['type'] ?? 'normal';
    
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 600 + (index * 100)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                // AI Profile Image (left side)
                if (!isUser) ...[
                  _buildAIProfileImage(),
                  SizedBox(width: 8),
                ],
                
                // Message Container
                Flexible(
                  child: Container(
                    margin: EdgeInsets.only(
                      bottom: 20,
                      left: isUser ? 0 : 0,
                      right: isUser ? 0 : 0,
                    ),
                    child: Hero(
                      tag: "message_$index",
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: isUser ? LinearGradient(
                              colors: [
                                Color(0xFF0B7285),
                                Color(0xFF0891B2),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ) : null,
                            color: isUser ? null : _getMessageColor(messageType),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(28),
                              topRight: Radius.circular(28),
                              bottomLeft: Radius.circular(isUser ? 28 : 8),
                              bottomRight: Radius.circular(isUser ? 8 : 28),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isUser 
                                  ? Color(0xFF0891B2).withOpacity(0.4) 
                                  : Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: Offset(0, 10),
                                spreadRadius: 0,
                              ),
                              if (isUser) BoxShadow(
                                color: Color(0xFF0B7285).withOpacity(0.2),
                                blurRadius: 40,
                                offset: Offset(0, 20),
                                spreadRadius: 5,
                              ),
                            ],
                            border: !isUser ? Border.all(
                              color: Color(0xFF0E7490).withOpacity(0.2),
                              width: 1,
                            ) : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isUser && messageType == 'medical_response')
                                _buildMedicalResponse(message['text'])
                              else
                                _buildNormalMessage(message, isUser, messageType),
                              
                              SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isUser 
                                        ? Colors.white.withOpacity(0.2) 
                                        : Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _formatTimestamp(message['timestamp']),
                                          style: TextStyle(
                                            color: isUser ? Colors.white.withOpacity(0.9) : Color(0xFF64748B),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (isUser) ...[
                                          SizedBox(width: 6),
                                          AnimatedBuilder(
                                            animation: _pulseAnimation,
                                            builder: (context, child) {
                                              return Transform.scale(
                                                scale: _pulseAnimation.value * 0.8,
                                                child: Icon(
                                                  Icons.check_circle,
                                                  color: Colors.white.withOpacity(0.9),
                                                  size: 12,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                
                // User Profile Image (right side)
                if (isUser) ...[
                  SizedBox(width: 8),
                  _buildUserProfileImage(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypingIndicator() {
    if (!showTypingIndicator) return SizedBox.shrink();
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // AI Profile Image
        _buildAIProfileImage(),
        SizedBox(width: 8),
        
        // Typing Container
        Flexible(
          child: Container(
            margin: EdgeInsets.only(bottom: 20),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                  bottomLeft: Radius.circular(8),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF0B7285).withOpacity(0.2),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
                border: Border.all(
                  color: Color(0xFF0E7490).withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Dr. AI is analyzing",
                        style: TextStyle(
                          color: Color(0xFF0E7490),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "Processing your symptoms...",
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: 12),
                  AnimatedBuilder(
                    animation: _typingAnimationController,
                    builder: (context, child) {
                      return Row(
                        children: List.generate(3, (index) {
                          final delay = index * 0.3;
                          final value = (_typingAnimationController.value + delay) % 1.0;
                          final opacity = 0.4 + (0.6 * (1 - (value - 0.5).abs() * 2).clamp(0.0, 1.0));
                          return AnimatedContainer(
                            duration: Duration(milliseconds: 200),
                            margin: EdgeInsets.symmetric(horizontal: 2),
                            height: 8,
                            width: 8,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF0B7285).withOpacity(opacity),
                                  Color(0xFF0891B2).withOpacity(opacity),
                                ],
                              ),
                              shape: BoxShape.circle,
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMedicalResponse(String text) {
    final sections = text.split('**').where((s) => s.trim().isNotEmpty).toList();
    List<Widget> widgets = [];
    
    for (int i = 0; i < sections.length; i++) {
      final section = sections[i].trim();
      
      if (section.contains('🔍 POSSIBLE CONDITIONS') ||
          section.contains('⚠️ IMMEDIATE PRECAUTIONS') ||
          section.contains('💊 MEDICINE RECOMMENDATIONS') ||
          section.contains('🏥 WHEN TO SEEK IMMEDIATE MEDICAL ATTENTION') ||
          section.contains('📋 RECOVERY TIMELINE & WELLNESS TIPS') ||
          section.contains('🔄 FOLLOW-UP RECOMMENDATIONS') ||
          section.contains('📊 SEVERITY ASSESSMENT')) {
        
        widgets.add(TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 800 + (i * 200)),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(20 * (1 - value), 0),
              child: Opacity(
                opacity: value,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(18),
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF1e40af).withOpacity(0.1),
                        Color(0xFF3730a3).withOpacity(0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Color(0xFF3B82F6).withOpacity(0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF3B82F6).withOpacity(0.1),
                        blurRadius: 20,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    section,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF0E7490),
                      letterSpacing: 0.5,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
            );
          },
        ));
      } else if (i + 1 < sections.length) {
        widgets.add(Container(
          padding: EdgeInsets.only(left: 16, bottom: 20, right: 12),
          child: Text(
            section,
            style: TextStyle(
              color: Color(0xFF0E7490),
              fontSize: 15,
              height: 1.7,
              letterSpacing: 0.3,
            ),
          ),
        ));
      }
    }
    
    if (widgets.isEmpty) {
      return Text(
        text,
        style: TextStyle(
          color: Color(0xFF0E7490),
          fontSize: 15,
          height: 1.7,
          letterSpacing: 0.3,
        ),
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _buildNormalMessage(Map<String, dynamic> message, bool isUser, String messageType) {
    IconData? icon = _getMessageIcon(messageType);
    Color textColor = isUser ? Colors.white : Color(0xFF0E7490);
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isUser && icon != null) ...[
          AnimatedBuilder(
            animation: _pulseAnimationController,
            builder: (context, child) {
              return Transform.scale(
                scale: messageType == 'greeting' ? _pulseAnimation.value : 1.0,
                child: Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _getIconColor(messageType).withOpacity(0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: _getIconColor(messageType),
                    size: 20,
                  ),
                ),
              );
            },
          ),
          SizedBox(width: 16),
        ],
        Expanded(
          child: Text(
            message['text'] ?? '',
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              height: 1.6,
              fontWeight: messageType == 'greeting' ? FontWeight.w600 : FontWeight.w400,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  Color _getMessageColor(String messageType) {
    switch (messageType) {
      case 'error':
        return Color(0xFFFEE2E2).withOpacity(0.9);
      case 'loading':
        return Colors.white.withOpacity(0.9);
      case 'disclaimer':
        return Color(0xFFFEF3C7).withOpacity(0.9);
      case 'greeting':
        return Colors.white.withOpacity(0.9);
      case 'medical_response':
        return Colors.white.withOpacity(0.8);
      default:
        return Colors.white.withOpacity(0.9);
    }
  }

  IconData? _getMessageIcon(String messageType) {
    switch (messageType) {
      case 'error':
        return Icons.error_outline_rounded;
      case 'loading':
        return Icons.hourglass_empty_rounded;
      case 'disclaimer':
        return Icons.info_outline_rounded;
      case 'greeting':
        return Icons.waving_hand_rounded;
      case 'question':
        return Icons.help_outline_rounded;
      case 'medical_response':
        return Icons.psychology_rounded;
      default:
        return Icons.chat_bubble_outline_rounded;
    }
  }

  Color _getIconColor(String messageType) {
    switch (messageType) {
      case 'error':
        return Color(0xFFEF4444);
      case 'loading':
        return Color(0xFF0B7285);
      case 'disclaimer':
        return Color(0xFFF59E0B);
      case 'greeting':
        return Color(0xFF0E7490);
      case 'question':
        return Color(0xFF0891B2);
      case 'medical_response':
        return Color(0xFF0B7285);
      default:
        return Color(0xFF64748B);
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    return "${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Animated Background
          _buildAnimatedBackground(),
          
          Column(
            children: [
              // Custom App Bar
              Container(
                padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0B7285),
                      Color(0xFF0891B2),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF0B7285).withOpacity(0.3),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Container(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Hero(
                        tag: "app_icon",
                        child: AnimatedBuilder(
                          animation: _pulseAnimationController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _pulseAnimation.value,
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFF0B7285),
                                      Color(0xFF0891B2),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  border: Border.all(color: Colors.white, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0xFF0891B2).withOpacity(0.4),
                                      blurRadius: 20,
                                      offset: Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.psychology_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  "Dr. AI Assistant", 
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 20,
                                    letterSpacing: 0.5,
                                  )
                                ),
                                SizedBox(width: 8),
                                AnimatedBuilder(
                                  animation: _pulseAnimationController,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: _pulseAnimation.value * 0.8,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: Color(0xFF10B981),
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Color(0xFF10B981).withOpacity(0.6),
                                              blurRadius: 8,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            Text(
                              "AI-Powered Health Analysis", 
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.3,
                              )
                            ),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF0B7285).withOpacity(0.1),
                              Color(0xFF0891B2).withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Color(0xFF0E7490).withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: IconButton(
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          onPressed: resetChat,
                          tooltip: "New Health Consultation",
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // Status Bar
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(
                      color: Color(0xFF0E7490).withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnimationController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _pulseAnimation.value * 0.8,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  Color(0xFF0B7285),
                                  Color(0xFF0891B2),
                                ],
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFF0B7285).withOpacity(0.6),
                                  blurRadius: 12,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "🔒 Secure & Confidential • AI Doctor Online • HIPAA Compliant",
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Messages
              Expanded(
                child: AnimatedBuilder(
                  animation: _fadeAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _slideAnimation.value),
                      child: Opacity(
                        opacity: _fadeAnimation.value,
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: EdgeInsets.only(top: 24, bottom: 16, left: 16, right: 16),
                          child: Column(
                            children: [
                              ...messages.asMap().entries.map((entry) {
                                final index = entry.key;
                                final message = entry.value;
                                return _buildMessage(message, index);
                              }),
                              if (showTypingIndicator) _buildTypingIndicator(),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              // Enhanced Input Area
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFE0F7FA).withOpacity(0.8),
                                Color(0xFFB2EBF2).withOpacity(0.6),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Color(0xFF0E7490).withOpacity(0.2),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFF0B7285).withOpacity(0.2),
                                blurRadius: 20,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            onSubmitted: (text) => handleUserInput(text.trim()),
                            enabled: !isLoading,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.send,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.4,
                              color: Color(0xFF0E7490),
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              hintText: isLoading 
                                ? "Dr. AI is processing your information..." 
                                : "Share your symptoms and health concerns...",
                              hintStyle: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 18,
                              ),
                              prefixIcon: Container(
                                padding: EdgeInsets.all(16),
                                child: Icon(
                                  Icons.edit_outlined,
                                  color: Color(0xFF64748B),
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 16),
                      AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isLoading 
                              ? [Colors.grey[600]!, Colors.grey[700]!]
                              : [
                                  Color(0xFF0B7285),
                                  Color(0xFF0891B2),
                                ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            if (!isLoading) BoxShadow(
                              color: Color(0xFF0891B2).withOpacity(0.4),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: AnimatedSwitcher(
                            duration: Duration(milliseconds: 300),
                            child: isLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.send_rounded,
                                  key: ValueKey('send'),
                                  color: Colors.white,
                                  size: 22,
                                ),
                          ),
                          onPressed: isLoading ? null : () {
                            final text = _controller.text.trim();
                            if (text.isNotEmpty) {
                              if (text.toLowerCase() == 'restart') {
                                resetChat();
                                _controller.clear();
                              } else {
                                handleUserInput(text);
                              }
                            }
                          },
                          padding: EdgeInsets.all(16),
                          constraints: BoxConstraints(
                            minWidth: 56,
                            minHeight: 56,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Custom Particle Painter for Background Animation
class ParticlePainter extends CustomPainter {
  final double animationValue;
  
  ParticlePainter(this.animationValue);
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(0xFF0B7285).withOpacity(0.1)
      ..style = PaintingStyle.fill;
    
    for (int i = 0; i < 20; i++) {
      final x = (size.width * (i / 20) + animationValue * 100) % size.width;
      final y = (size.height * math.sin(i + animationValue * 2)) % size.height;
      final radius = 1 + math.sin(animationValue * 3 + i) * 2;
      
      canvas.drawCircle(
        Offset(x, y.abs()),
        radius,
        paint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}