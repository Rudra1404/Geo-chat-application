import 'dart:async';
import 'package:flutter/material.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

class MessageInput extends StatefulWidget {
  final Color serverColor;
  final Function(String) onSend;
  final Function(bool) onTypingChanged;

  const MessageInput({
    super.key,
    required this.serverColor,
    required this.onSend,
    required this.onTypingChanged,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _showEmojiPicker = false;
  Timer? _typingTimer;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                // Emoji button
                IconButton(
                  icon: Icon(
                    _showEmojiPicker 
                        ? Icons.keyboard 
                        : Icons.emoji_emotions_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onPressed: _toggleEmojiPicker,
                ),
                
                // Text field
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      decoration: const InputDecoration(
                        hintText: 'Message',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      maxLines: 4,
                      minLines: 1,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: _onTextChanged,
                    ),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Send button
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  child: Material(
                    color: widget.serverColor,
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      onTap: _sendMessage,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // Emoji picker
        if (_showEmojiPicker)
          SizedBox(
            height: 250,
            child: EmojiPicker(
              onEmojiSelected: (category, emoji) {
                _controller.text += emoji.emoji;
                _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length),
                );
              },
              config: Config(
                height: 256,
                checkPlatformCompatibility: true,
                emojiViewConfig: EmojiViewConfig(
                  columns: 7,
                  emojiSizeMax: 28.0,
                  verticalSpacing: 0,
                  horizontalSpacing: 0,
                  backgroundColor: colorScheme.surface,
                  recentsLimit: 28,
                ),
                categoryViewConfig: CategoryViewConfig(
                  backgroundColor: colorScheme.surface,
                  indicatorColor: widget.serverColor,
                ),
                bottomActionBarConfig: BottomActionBarConfig(
                  backgroundColor: colorScheme.surface,
                ),
                skinToneConfig: SkinToneConfig(
                  enabled: true,
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _toggleEmojiPicker() {
    if (_showEmojiPicker) {
      _focusNode.requestFocus();
    } else {
      _focusNode.unfocus();
    }
    setState(() => _showEmojiPicker = !_showEmojiPicker);
  }

  void _onTextChanged(String text) {
    // Notify typing started
    widget.onTypingChanged(text.isNotEmpty);
    
    // Reset typing timer
    _typingTimer?.cancel();
    if (text.isNotEmpty) {
      _typingTimer = Timer(const Duration(seconds: 2), () {
        widget.onTypingChanged(false);
      });
    }
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    widget.onSend(text);
    _controller.clear();
    widget.onTypingChanged(false);
    
    if (_showEmojiPicker) {
      setState(() => _showEmojiPicker = false);
    }
    _focusNode.requestFocus();
  }
}
