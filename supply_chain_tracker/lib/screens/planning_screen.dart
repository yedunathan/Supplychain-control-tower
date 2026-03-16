import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:uuid/uuid.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../utils/web_utils.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import '../theme/colors.dart';
import '../widgets/border_beam.dart';
import '../widgets/gemini_splash/gemini_splash.dart';
import '../services/api_service.dart';

class PlanningScreen extends StatefulWidget {
  final bool isVisible;

  const PlanningScreen({
    super.key,
    this.isVisible = false,
  });

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  // Chat state
  final List<types.Message> _messages = [];
  final _user = const types.User(id: 'user-1', firstName: 'You');
  final _assistant = const types.User(
    id: 'assistant-1',
    firstName: 'Supply Chain Planning Agent',
  );
  final TextEditingController _textController = TextEditingController();
  bool _isLoading = false;

  // Splash animation state
  bool _showSplash = false;
  bool _hasPlayedSplash = false;
  final GlobalKey<GeminiSplashState> _splashKey = GlobalKey();

  // Notification state
  bool _showPromoNotification = false;
  bool _promoNotificationDismissed = false;
  bool _showPromoSentConfirmation = false;
  bool _showBatchNotification = false;
  bool _batchNotificationDismissed = false;
  bool _showTruckNotification = false;
  bool _truckNotificationDismissed = false;
  Timer? _promoNotificationTimer;
  Timer? _batchNotificationTimer;
  Timer? _truckNotificationTimer;

  @override
  void initState() {
    super.initState();
    // Add welcome message
    _addInitialMessage();
  }

  @override
  void didUpdateWidget(PlanningScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Trigger splash when tab becomes visible for the first time
    if (widget.isVisible && !oldWidget.isVisible && !_hasPlayedSplash) {
      setState(() {
        _showSplash = true;
        _hasPlayedSplash = true;
      });
    }
    // Start all notification timers when tab becomes visible
    if (widget.isVisible && !oldWidget.isVisible) {
      _startNotificationTimers();
    }
    // Cancel timers if user leaves the tab
    if (!widget.isVisible && oldWidget.isVisible) {
      _promoNotificationTimer?.cancel();
      _batchNotificationTimer?.cancel();
      _truckNotificationTimer?.cancel();
    }
  }

  void _onSplashComplete() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _showSplash = false;
        });
        // Start notifications after chat window appears
        _startNotificationTimers();
      }
    });
  }

  void _startNotificationTimers() {
    // Promo notification: show shortly after chat appears
    if (!_promoNotificationDismissed) {
      _promoNotificationTimer?.cancel();
      _promoNotificationTimer = Timer(const Duration(seconds: 2), () {
        if (mounted && !_promoNotificationDismissed) {
          setState(() {
            _showPromoNotification = true;
          });
        }
      });
    }
    // Batch notification: show after 20 seconds
    if (!_batchNotificationDismissed) {
      _batchNotificationTimer?.cancel();
      _batchNotificationTimer = Timer(const Duration(seconds: 20), () {
        if (mounted && !_batchNotificationDismissed) {
          setState(() {
            _showBatchNotification = true;
          });
        }
      });
    }
    // Truck notification: show after 35 seconds
    if (!_truckNotificationDismissed) {
      _truckNotificationTimer?.cancel();
      _truckNotificationTimer = Timer(const Duration(seconds: 35), () {
        if (mounted && !_truckNotificationDismissed) {
          setState(() {
            _showTruckNotification = true;
          });
        }
      });
    }
  }

  void _dismissPromoNotification() {
    setState(() {
      _showPromoNotification = false;
      _promoNotificationDismissed = true;
      _showPromoSentConfirmation = false;
    });
  }

  void _dismissBatchNotification() {
    setState(() {
      _showBatchNotification = false;
      _batchNotificationDismissed = true;
    });
    _batchNotificationTimer?.cancel();
  }

  void _dismissTruckNotification() {
    setState(() {
      _showTruckNotification = false;
      _truckNotificationDismissed = true;
    });
    _truckNotificationTimer?.cancel();
  }

  void _handlePromoYes() {
    setState(() {
      _showPromoSentConfirmation = true;
    });
    // Auto-dismiss after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _dismissPromoNotification();
      }
    });
  }

  void _handlePromoReview() {
    _dismissPromoNotification();
    _handleSubmitted('Show me the inventory data from Happy Health Foods for organic bananas so I can review before deciding on the promotion');
  }

  void _handleViewBatches() {
    _dismissBatchNotification();
    _handleSubmitted('Show me the 50 new batches allocated to today\'s shipments');
  }

  @override
  void dispose() {
    _textController.dispose();
    _promoNotificationTimer?.cancel();
    _batchNotificationTimer?.cancel();
    _truckNotificationTimer?.cancel();
    super.dispose();
  }

  void _addInitialMessage() {
    final textMessage = types.TextMessage(
      author: _assistant,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text:
          'Hello! I\'m your Supply Chain Planning Agent. I can help you with inventory queries, shipment tracking, and data insights. How can I assist you today?',
    );

    setState(() {
      _messages.insert(0, textMessage);
    });
  }

  void _handleSendPressed(types.PartialText message) {
    final textMessage = types.TextMessage(
      author: _user,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text: message.text,
    );

    setState(() {
      _messages.insert(0, textMessage);
    });

    // Simulate assistant response (placeholder for backend integration)
    _simulateAssistantResponse(message.text);
  }

  Future<void> _simulateAssistantResponse(String userMessage) async {
    // Show loading state
    setState(() {
      _isLoading = true;
    });

    // Create a placeholder message for streaming updates
    final messageId = const Uuid().v4();
    final placeholderMessage = types.TextMessage(
      author: _assistant,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: messageId,
      text: '',
    );

    setState(() {
      _messages.insert(0, placeholderMessage);
    });

    try {
      // Build the conversation history for context
      final conversationMessages = _messages.reversed.where((msg) => msg.id != messageId).map((msg) {
        return {
          'role': msg.author.id == _user.id ? 'user' : 'assistant',
          'content': (msg as types.TextMessage).text,
        };
      }).toList();

      // Make streaming API call
      final request = http.Request(
        'POST',
        Uri.parse('${ApiService.baseUrl}/api/chat/stream'),
      );
      request.headers['Content-Type'] = 'application/json';
      request.body = json.encode({
        'messages': conversationMessages,
      });

      final streamedResponse = await request.send();

      if (!mounted) return;

      if (streamedResponse.statusCode == 200) {
        String accumulatedText = '';

        // Listen to the stream
        await for (var chunk in streamedResponse.stream.transform(utf8.decoder)) {
          if (!mounted) break;

          // Parse SSE data
          final lines = chunk.split('\n');
          for (var line in lines) {
            if (line.startsWith('data: ')) {
              final dataStr = line.substring(6);
              try {
                final data = json.decode(dataStr);

                if (data['done'] == true) {
                  // Stream complete
                  setState(() {
                    _isLoading = false;
                  });
                  break;
                } else if (data['error'] != null) {
                  // Handle error
                  setState(() {
                    _isLoading = false;
                    _messages.removeWhere((msg) => msg.id == messageId);
                    _messages.insert(0, types.TextMessage(
                      author: _assistant,
                      createdAt: DateTime.now().millisecondsSinceEpoch,
                      id: const Uuid().v4(),
                      text: 'Sorry, I encountered an error: ${data['error']}',
                    ));
                  });
                  return;
                } else if (data['content'] != null) {
                  // Update message with new content
                  accumulatedText += data['content'];

                  setState(() {
                    final index = _messages.indexWhere((msg) => msg.id == messageId);
                    if (index != -1) {
                      _messages[index] = types.TextMessage(
                        author: _assistant,
                        createdAt: DateTime.now().millisecondsSinceEpoch,
                        id: messageId,
                        text: accumulatedText,
                      );
                    }
                  });
                }
              } catch (e) {
                // Ignore JSON parse errors for incomplete chunks
              }
            }
          }
        }

        setState(() {
          _isLoading = false;
        });
      } else {
        // Handle error
        setState(() {
          _isLoading = false;
          _messages.removeWhere((msg) => msg.id == messageId);
          _messages.insert(0, types.TextMessage(
            author: _assistant,
            createdAt: DateTime.now().millisecondsSinceEpoch,
            id: const Uuid().v4(),
            text: 'Sorry, I encountered an error. Please try again.',
          ));
        });
      }
    } catch (e) {
      if (!mounted) return;

      // Handle network or parsing errors
      setState(() {
        _isLoading = false;
        _messages.removeWhere((msg) => msg.id == messageId);
        _messages.insert(0, types.TextMessage(
          author: _assistant,
          createdAt: DateTime.now().millisecondsSinceEpoch,
          id: const Uuid().v4(),
          text: 'Sorry, I couldn\'t connect to the server. Please check your connection.',
        ));
      });
    }
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
    });
    // Add welcome message back after clearing
    _addInitialMessage();
  }

  Future<void> _launchAgentBricksUrl() async {
    await openUrl('https://www.databricks.com/product/artificial-intelligence/agent-bricks?itm_data=product-artificialintelligence-alertbar-agentbricks');
  }

  Widget _buildAgentBricksBanner(bool isDark) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _launchAgentBricksUrl,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // AI icon
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 10),
              // Text
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Powered by',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.7),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Mosaic AI',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Agent Bricks',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.open_in_new_rounded,
                size: 10,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleSubmitted(String text) {
    if (text.trim().isEmpty || _isLoading) return;

    final textMessage = types.TextMessage(
      author: _user,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text: text,
    );

    setState(() {
      _messages.insert(0, textMessage);
    });

    _textController.clear();
    _simulateAssistantResponse(text);
  }

  Widget _buildTextMessage(types.TextMessage message, {required int messageWidth, required bool showName}) {
    final theme = ShadTheme.of(context);
    final isUser = message.author.id == _user.id;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isUser ? AppColors.lava600 : theme.colorScheme.muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: GptMarkdown(
        message.text,
        style: TextStyle(
          color: isUser ? Colors.white : theme.colorScheme.foreground,
          fontSize: 15,
        ),
      ),
    );
  }

  Widget _buildInputWidget(ShadThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.card,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.border.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: BorderBeam(
              duration: 4,
              borderWidth: 2,
              colorFrom: AppColors.lava600,
              colorTo: AppColors.lava500,
              staticBorderColor: theme.colorScheme.border,
              borderRadius: BorderRadius.circular(24),
              padding: EdgeInsets.zero,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.background,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _textController,
                  enabled: !_isLoading,
                  style: TextStyle(
                    color: theme.colorScheme.foreground,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    hintText: _isLoading ? 'Waiting for response...' : 'Message',
                    hintStyle: TextStyle(
                      color: theme.colorScheme.mutedForeground,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: _handleSubmitted,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              gradient: _isLoading
                ? LinearGradient(
                    colors: [Colors.grey.shade400, Colors.grey.shade500],
                  )
                : AppColors.sunriseGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              onPressed: _isLoading ? null : () => _handleSubmitted(_textController.text),
              icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.send_rounded, color: Colors.white),
              tooltip: _isLoading ? 'Sending...' : 'Send',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatContent(ShadThemeData theme, bool isDark) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.colorScheme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.border,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
              blurRadius: 24,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // Chat header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.sunriseGradient,
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Supply Chain Planning Agent',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (_isLoading) ...[
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Thinking...',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ] else
                              const Text(
                                'Online • Ready to help with planning and insights',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildAgentBricksBanner(isDark),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: _clearChat,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    tooltip: 'Clear chat',
                  ),
                ],
              ),
            ),
            // Chat messages
            Expanded(
              child: Chat(
                messages: _messages,
                onSendPressed: _handleSendPressed,
                user: _user,
                theme: DefaultChatTheme(
                  backgroundColor: theme.colorScheme.card,
                  primaryColor: AppColors.lava600,
                  secondaryColor: theme.colorScheme.muted,
                  inputBackgroundColor: theme.colorScheme.background,
                  inputTextColor: theme.colorScheme.foreground,
                  inputBorderRadius: BorderRadius.circular(24),
                  messageBorderRadius: 12,
                  inputPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  receivedMessageBodyTextStyle: TextStyle(
                    color: theme.colorScheme.foreground,
                    fontSize: 15,
                  ),
                  sentMessageBodyTextStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                  inputTextStyle: TextStyle(
                    color: theme.colorScheme.foreground,
                    fontSize: 15,
                  ),
                ),
                showUserAvatars: true,
                showUserNames: false,
                customBottomWidget: _buildInputWidget(theme, isDark),
                textMessageBuilder: _buildTextMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoNotificationCard(ShadThemeData theme, bool isDark) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 340,
        decoration: BoxDecoration(
          color: isDark ? AppColors.navy800 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.blue600.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.blue600.withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              decoration: BoxDecoration(
                color: AppColors.blue600.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(13),
                  topRight: Radius.circular(13),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.blue600.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: AppColors.blue600,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Promotion Recommendation',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isDark ? Colors.white : AppColors.navy800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _dismissPromoNotification,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: isDark ? Colors.white54 : AppColors.navy800.withValues(alpha: 0.4),
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ),
            // Message body or confirmation
            if (_showPromoSentConfirmation) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.green600.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.green600,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Notifications sent',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green600,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: isDark ? Colors.white.withValues(alpha: 0.9) : AppColors.navy800,
                    ),
                    children: [
                      const TextSpan(
                        text: 'I have reviewed the inventory data received from ',
                      ),
                      TextSpan(
                        text: 'Happy Health Foods',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.navy800,
                        ),
                      ),
                      const TextSpan(
                        text: '. I recommend we run a promotion for ',
                      ),
                      TextSpan(
                        text: 'Organic Bananas',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.blue600,
                        ),
                      ),
                      const TextSpan(
                        text: '.\n\nDo you want me to send a notification to the promotion team and the customer?',
                      ),
                    ],
                  ),
                ),
              ),
              // Action buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _handlePromoReview,
                        icon: const Icon(Icons.rate_review_rounded, size: 16),
                        label: const Text('Review'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.blue600,
                          side: const BorderSide(color: AppColors.blue600),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _handlePromoYes,
                        icon: const Icon(Icons.send_rounded, size: 16),
                        label: const Text('Yes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.blue600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTruckNotificationCard(ShadThemeData theme, bool isDark) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 380,
        decoration: BoxDecoration(
          color: isDark ? AppColors.navy800 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.yellow600.withValues(alpha: 0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.yellow600.withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              decoration: BoxDecoration(
                color: AppColors.yellow600.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(13),
                  topRight: Radius.circular(13),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.yellow600.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.local_shipping_rounded,
                      color: AppColors.yellow600,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Logistics Alert',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isDark ? Colors.white : AppColors.navy800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _dismissTruckNotification,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: isDark ? Colors.white54 : AppColors.navy800.withValues(alpha: 0.4),
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ),
            // Message body
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: isDark ? Colors.white.withValues(alpha: 0.9) : AppColors.navy800,
                  ),
                  children: [
                    const TextSpan(
                      text: 'The logistics team and the driver of ',
                    ),
                    TextSpan(
                      text: 'Truck 001',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.navy800,
                      ),
                    ),
                    const TextSpan(
                      text: ', destined for the ',
                    ),
                    TextSpan(
                      text: 'Atlanta Distribution Center (DC)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.navy800,
                      ),
                    ),
                    const TextSpan(
                      text: ', have been formally notified regarding an urgent maintenance requirement stemming from a ',
                    ),
                    TextSpan(
                      text: 'high probability of refrigeration system failure',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.yellow600,
                      ),
                    ),
                    const TextSpan(
                      text: '.\n\nWe possess adequate inventory to fulfill outstanding customer orders. Currently, ',
                    ),
                    TextSpan(
                      text: 'no impact on the Fill Rate',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.green600,
                      ),
                    ),
                    const TextSpan(
                      text: ' has been identified.',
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

  Widget _buildBatchNotificationCard(ShadThemeData theme, bool isDark) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 340,
        decoration: BoxDecoration(
          color: isDark ? AppColors.navy800 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.green600.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.green600.withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and close button
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              decoration: BoxDecoration(
                color: AppColors.green600.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(13),
                  topRight: Radius.circular(13),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.green600.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.green600,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AI Agent Update',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isDark ? Colors.white : AppColors.navy800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _dismissBatchNotification,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: isDark ? Colors.white54 : AppColors.navy800.withValues(alpha: 0.4),
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ),
            // Message body
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: isDark ? Colors.white.withValues(alpha: 0.9) : AppColors.navy800,
                  ),
                  children: [
                    const TextSpan(
                      text: 'I have allocated ',
                    ),
                    TextSpan(
                      text: '50 new batches',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.navy800,
                      ),
                    ),
                    const TextSpan(
                      text: ' to today\'s shipments which will save us ',
                    ),
                    TextSpan(
                      text: '\$50k in spoilage',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.green600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Action button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _handleViewBatches,
                  icon: const Icon(Icons.visibility_rounded, size: 16),
                  label: const Text('View Batches'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: Stack(
        children: [
          // Main chat content
          AnimatedOpacity(
            opacity: _showSplash ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 500),
            child: _buildChatContent(theme, isDark),
          ),
          // Gemini splash overlay
          if (_showSplash)
            Positioned.fill(
              child: GeminiSplash(
                key: _splashKey,
                onAnimationComplete: _onSplashComplete,
                duration: const Duration(milliseconds: 3000),
                primaryColor: AppColors.lava500,
                secondaryColor: AppColors.lava600,
              ),
            ),
          // Notification stack — positioned bottom-right, column layout prevents overlap
          Positioned(
            bottom: 100,
            right: 32,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Truck notification (appears after 35s)
                AnimatedSlide(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  offset: _showTruckNotification ? Offset.zero : const Offset(1.2, 0),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _showTruckNotification ? 1.0 : 0.0,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _showTruckNotification
                          ? _buildTruckNotificationCard(theme, isDark)
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
                // Promo notification (appears after chat window)
                AnimatedSlide(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  offset: _showPromoNotification ? Offset.zero : const Offset(1.2, 0),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _showPromoNotification ? 1.0 : 0.0,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _showPromoNotification
                          ? _buildPromoNotificationCard(theme, isDark)
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
                // Batch notification (appears after 20s)
                AnimatedSlide(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  offset: _showBatchNotification ? Offset.zero : const Offset(1.2, 0),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _showBatchNotification ? 1.0 : 0.0,
                    child: _showBatchNotification
                        ? _buildBatchNotificationCard(theme, isDark)
                        : const SizedBox.shrink(),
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
