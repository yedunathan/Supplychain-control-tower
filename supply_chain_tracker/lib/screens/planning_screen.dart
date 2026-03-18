import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final FocusNode _inputFocusNode = FocusNode();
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
  bool _showBatchTable = false;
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
    setState(() {
      _showBatchTable = !_showBatchTable;
    });
  }

  // ignore: unused_element
  void _showBatchesDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const batches = [
      {'batch': 'FF-APP-260116-020', 'harvest_date': '2026-01-16', 'grower': 'FreshHarvest Farms'},
    ];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: isDark ? AppColors.navy800 : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 620,
          constraints: const BoxConstraints(maxHeight: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.green600.withValues(alpha: 0.08),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.green600.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.local_shipping_rounded, color: AppColors.green600, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Allocated Batches — Immediate Attention',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: isDark ? Colors.white : AppColors.navy800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '14 batches prioritized to prevent spoilage',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white54 : AppColors.navy800.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, size: 20, color: isDark ? Colors.white54 : AppColors.navy800.withValues(alpha: 0.4)),
                    ),
                  ],
                ),
              ),
              // Table header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text('Batch Number', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: isDark ? Colors.white70 : AppColors.navy800.withValues(alpha: 0.6))),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text('Harvest Date', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: isDark ? Colors.white70 : AppColors.navy800.withValues(alpha: 0.6))),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text('Packer / Grower', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: isDark ? Colors.white70 : AppColors.navy800.withValues(alpha: 0.6))),
                    ),
                  ],
                ),
              ),
              // Table rows
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: batches.length,
                  itemBuilder: (context, index) {
                    final b = batches[index];
                    final isEven = index % 2 == 0;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      color: isEven
                          ? (isDark ? Colors.white.withValues(alpha: 0.03) : AppColors.oatLight)
                          : Colors.transparent,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              b['batch']!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : AppColors.navy800,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              b['harvest_date']!,
                              style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : AppColors.navy800),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              b['grower']!,
                              style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : AppColors.navy800),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              // Footer
              Container(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 14, color: AppColors.green600),
                    const SizedBox(width: 8),
                    Text(
                      'Source: packer_shipment_certificate_silver • Freshness: Immediate Attention',
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : AppColors.navy800.withValues(alpha: 0.4)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _inputFocusNode.dispose();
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
      child: SelectionArea(
        child: GptMarkdown(
          message.text,
          style: TextStyle(
            color: isUser ? Colors.white : theme.colorScheme.foreground,
            fontSize: 15,
          ),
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
                child: KeyboardListener(
                  focusNode: _inputFocusNode,
                  onKeyEvent: (event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.enter &&
                        !HardwareKeyboard.instance.isShiftPressed) {
                      if (!_isLoading && _textController.text.trim().isNotEmpty) {
                        _handleSubmitted(_textController.text);
                      }
                    }
                  },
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
                  ),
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
        width: 380,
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

  static const _immediateAttentionBatches = [
    {'batch': 'FF-APP-260116-020', 'date': '2026-01-16', 'grower': 'FreshHarvest Farms'},
    {'batch': 'PFG-CAR-260116-008', 'date': '2026-01-16', 'grower': 'Prairie Fresh Growers'},
    {'batch': 'OBO-TOM-260117-003', 'date': '2026-01-17', 'grower': 'Ocean Breeze Organics'},
    {'batch': 'PFG-LET-260117-043', 'date': '2026-01-17', 'grower': 'Prairie Fresh Growers'},
    {'batch': 'DFF-BLU-260117-007', 'date': '2026-01-17', 'grower': 'Desert Fresh Farms'},
    {'batch': 'PPP-APP-260117-023', 'date': '2026-01-17', 'grower': 'Prime Produce Partners'},
    {'batch': 'FF-CAR-260117-034', 'date': '2026-01-17', 'grower': 'FreshHarvest Farms'},
    {'batch': 'SOG-APP-260118-015', 'date': '2026-01-18', 'grower': 'Sunrise Organic Growers'},
    {'batch': 'GFA-STR-260118-027', 'date': '2026-01-18', 'grower': 'Golden Fields Agriculture'},
    {'batch': 'PFG-CAR-260118-005', 'date': '2026-01-18', 'grower': 'Prairie Fresh Growers'},
    {'batch': 'SOG-AVO-260118-001', 'date': '2026-01-18', 'grower': 'Sunrise Organic Growers'},
    {'batch': 'MVO-BLU-260118-048', 'date': '2026-01-18', 'grower': 'Mountain View Organics'},
    {'batch': 'SHC-AVO-260118-016', 'date': '2026-01-18', 'grower': 'Sunshine Harvest Co.'},
    {'batch': 'OBO-APP-260118-012', 'date': '2026-01-18', 'grower': 'Ocean Breeze Organics'},
  ];

  Widget _buildBatchNotificationCard(ShadThemeData theme, bool isDark) {
    return Material(
      color: Colors.transparent,
      child: Container(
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
                      text: '14 new batches',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.navy800,
                      ),
                    ),
                    const TextSpan(
                      text: ' to todays shipments which will save us ',
                    ),
                    TextSpan(
                      text: '\$50K in spoilage',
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
              padding: EdgeInsets.fromLTRB(16, 4, 16, _showBatchTable ? 8 : 14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _handleViewBatches,
                  icon: Icon(_showBatchTable ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16),
                  label: Text(_showBatchTable ? 'Hide Batches' : 'View Batches'),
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
            // Inline batch table
            if (_showBatchTable) ...[
              Divider(height: 1, color: isDark ? Colors.white12 : Colors.black12),
              // Table header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: isDark ? Colors.white.withValues(alpha: 0.04) : AppColors.oatMedium,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text('Batch #', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: isDark ? Colors.white60 : AppColors.navy800.withValues(alpha: 0.5))),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text('Harvest Date', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: isDark ? Colors.white60 : AppColors.navy800.withValues(alpha: 0.5))),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text('Packer / Grower', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: isDark ? Colors.white60 : AppColors.navy800.withValues(alpha: 0.5))),
                    ),
                  ],
                ),
              ),
              // Table rows
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: _immediateAttentionBatches.length,
                  itemBuilder: (context, index) {
                    final b = _immediateAttentionBatches[index];
                    final isEven = index % 2 == 0;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      color: isEven
                          ? (isDark ? Colors.white.withValues(alpha: 0.02) : AppColors.oatLight)
                          : Colors.transparent,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              b['batch']!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : AppColors.navy800,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              b['date']!,
                              style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : AppColors.navy800),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              b['grower']!,
                              style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : AppColors.navy800),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              // Footer
              Container(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(13),
                    bottomRight: Radius.circular(13),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 12, color: AppColors.green600),
                    const SizedBox(width: 6),
                    Text(
                      'Freshness: Immediate Attention • 14 batches',
                      style: TextStyle(fontSize: 10, color: isDark ? Colors.white38 : AppColors.navy800.withValues(alpha: 0.4)),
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

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final hasAnyNotification = _showTruckNotification || _showPromoNotification || _showBatchNotification;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: Stack(
        children: [
          // Main layout: chat + notification panel side by side
          AnimatedOpacity(
            opacity: _showSplash ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 500),
            child: Row(
              children: [
                // Chat content takes remaining space
                Expanded(
                  child: _buildChatContent(theme, isDark),
                ),
                // Notification panel on the right
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  width: hasAnyNotification ? (_showBatchTable ? 520 : 380) : 0,
                  child: hasAnyNotification
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(0, 24, 24, 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Batch notification (appears after 20s)
                            AnimatedSlide(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeOutCubic,
                              offset: _showBatchNotification ? Offset.zero : const Offset(1.2, 0),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 300),
                                opacity: _showBatchNotification ? 1.0 : 0.0,
                                child: _showBatchNotification
                                    ? Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _buildBatchNotificationCard(theme, isDark),
                                      )
                                    : const SizedBox.shrink(),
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
                                child: _showPromoNotification
                                    ? Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _buildPromoNotificationCard(theme, isDark),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                            // Truck notification (appears after 35s)
                            AnimatedSlide(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeOutCubic,
                              offset: _showTruckNotification ? Offset.zero : const Offset(1.2, 0),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 300),
                                opacity: _showTruckNotification ? 1.0 : 0.0,
                                child: _showTruckNotification
                                    ? Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _buildTruckNotificationCard(theme, isDark),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
                ),
              ],
            ),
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
        ],
      ),
    );
  }
}
