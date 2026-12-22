import 'dart:async';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/core/utils/image_provider_helper.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_state_notifier.dart';
import 'package:thae_nge_lay/features/chat/data/services/audio_recorder_service.dart';
import 'package:thae_nge_lay/features/chat/presentation/controllers/chat_messages_notifier.dart';
import 'package:thae_nge_lay/features/chat/presentation/widgets/wd_chat_app_bar.dart';
import 'package:thae_nge_lay/features/chat/presentation/widgets/wd_chat_input_bar.dart';
import 'package:thae_nge_lay/features/chat/presentation/widgets/wd_chat_message_list.dart';
import 'package:thae_nge_lay/features/gifting/presentation/widgets/wd_gift_selection_sheet.dart';
import 'package:thae_nge_lay/features/home/controllers/couple_media_controller.dart';
import 'package:thae_nge_lay/features/location/presentation/widgets/wd_partner_live_status_bar.dart';

class ChatScreen extends HookConsumerWidget {
  final VoidCallback? onOpenGiftingSheet;
  final bool hasBottomNavBar;
  final double bottomNavHeight;

  const ChatScreen({
    super.key,
    this.onOpenGiftingSheet,
    this.hasBottomNavBar = true,
    this.bottomNavHeight = 76.0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textController = useTextEditingController();
    final scrollController = useScrollController();
    final isRecording = useState(false);

    Future<void> stopAndSendVoice() async {
      final recorder = ref.read(audioRecorderServiceProvider);
      final result = await recorder.stopRecording();

      if (context.mounted) {
        isRecording.value = false;
      }

      if (result != null) {
        await ref.read(chatMessagesProvider.notifier).sendVoiceMessage(
              audioPath: result.path,
              durationSeconds: result.durationSeconds,
              waveforms: result.waveforms,
            );
      }
    }

    useEffect(() {
      return () {
        final recorder = ref.read(audioRecorderServiceProvider);
        if (recorder.isRecording) {
          recorder.cancelRecording();
        }
      };
    }, const []);

    Future<void> onSendText() async {
      final text = textController.text.trim();
      if (text.isEmpty) return;

      textController.clear();
      await ref.read(chatMessagesProvider.notifier).sendTextMessage(text);
    }

    Future<void> startVoiceRecording() async {
      final recorder = ref.read(audioRecorderServiceProvider);
      final started = await recorder.startRecording(
        onMaxDurationReached: () {
          if (context.mounted) {
            stopAndSendVoice();
          }
        },
      );
      if (!started) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Microphone permission required to record voice notes.',
              ),
              backgroundColor: BelieveColors.error,
            ),
          );
        }
        return;
      }

      if (context.mounted) {
        isRecording.value = true;
      }
    }

    Future<void> cancelVoiceRecording() async {
      final recorder = ref.read(audioRecorderServiceProvider);
      await recorder.cancelRecording();

      if (context.mounted) {
        isRecording.value = false;
      }
    }

    final user = ref.watch(authStateProvider);
    final media = ref.watch(coupleMediaProvider);
    final messagesAsync = ref.watch(chatMessagesProvider);

    final safeAreaBottom = MediaQuery.paddingOf(context).bottom;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = keyboardHeight > 0;

    final dynamicBottomSpacing = isKeyboardOpen
        ? 10.h
        : (hasBottomNavBar
              ? (bottomNavHeight + safeAreaBottom + 8.h)
              : (safeAreaBottom > 0 ? safeAreaBottom : 12.h));

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: BelieveColors.background,
      appBar: WdChatAppBar(partnerName: media.partnerName),
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: 0.10,
                    child: SafeCoupleImage(
                      imagePath: media.coverPhotoPath,
                      fit: BoxFit.cover,
                      fallbackUrl: kDefaultFallbackImageUrl,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          BelieveColors.background.withValues(alpha: 0.72),
                          BelieveColors.background.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const PartnerLiveStatusBar(),
                Expanded(
                  child: GestureDetector(
                    onTap: () => FocusScope.of(context).unfocus(),
                    behavior: HitTestBehavior.translucent,
                    child: messagesAsync.when(
                      data: (messages) => WdChatMessageList(
                        messages: messages,
                        scrollController: scrollController,
                        currentUserId: user?.id,
                      ),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('Error: $e')),
                    ),
                  ),
                ),
                WdChatInputBar(
                  textController: textController,
                  isRecording: isRecording.value,
                  onSendText: onSendText,
                  onStartVoiceRecording: startVoiceRecording,
                  onStopAndSendVoice: stopAndSendVoice,
                  onCancelVoiceRecording: cancelVoiceRecording,
                  onOpenGifting:
                      onOpenGiftingSheet ??
                      () => GiftSelectionSheet.show(context),
                  dynamicBottomSpacing: dynamicBottomSpacing,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
