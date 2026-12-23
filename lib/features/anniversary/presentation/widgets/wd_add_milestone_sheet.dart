import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/core/utils/zodiac_helper.dart';

class WdAddMilestoneSheet extends HookWidget {
  final Future<void> Function({
    required String title,
    required DateTime targetDate,
    required bool isRecurringAnnual,
    required String iconEmoji,
    required String note,
  }) onSave;

  const WdAddMilestoneSheet({
    super.key,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required Future<void> Function({
      required String title,
      required DateTime targetDate,
      required bool isRecurringAnnual,
      required String iconEmoji,
      required String note,
    }) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => WdAddMilestoneSheet(onSave: onSave),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleController = useTextEditingController();
    final selectedDate = useState(DateTime.now().add(const Duration(days: 30)));
    final isAnnual = useState(true);
    final selectedEmoji = useState('favorite');

    const emojis = [
      'favorite',
      'diamond',
      'flight',
      'mail',
      'cake',
      'beach_access',
      'celebration',
      'home',
    ];

    return Container(
      decoration: BoxDecoration(
        color: BelieveColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      padding: EdgeInsets.only(
        top: 20.h,
        left: 20.w,
        right: 20.w,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: BelieveColors.border,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'Add Couple Milestone',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: BelieveColors.textPrimary,
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              height: 48.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: emojis.length,
                itemBuilder: (context, index) {
                  final emoji = emojis[index];
                  final isSelected = emoji == selectedEmoji.value;
                  return GestureDetector(
                    onTap: () => selectedEmoji.value = emoji,
                    child: Container(
                      margin: EdgeInsets.only(right: 8.w),
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? BelieveColors.primarySoft
                            : BelieveColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isSelected
                              ? BelieveColors.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          ZodiacHelper.milestoneIcon(emoji),
                          size: 22.sp,
                          color: isSelected
                              ? BelieveColors.primary
                              : BelieveColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 16.h),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                hintText: 'e.g. 500 Days of Us, First Trip Together',
              ),
            ),
            SizedBox(height: 12.h),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate.value,
                  firstDate: DateTime(2010),
                  lastDate: DateTime(2035),
                );
                if (picked != null && context.mounted) {
                  selectedDate.value = picked;
                }
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 14.h,
                ),
                decoration: BoxDecoration(
                  color: BelieveColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: BelieveColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      color: BelieveColors.primary,
                    ),
                    SizedBox(width: 10.w),
                    Text(
                      DateFormat('MMMM d, yyyy').format(selectedDate.value),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: BelieveColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12.h),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Recurring Annually',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: BelieveColors.textPrimary,
                ),
              ),
              subtitle: Text(
                'Repeats every year automatically',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: BelieveColors.textSecondary,
                ),
              ),
              activeThumbColor: BelieveColors.primary,
              value: isAnnual.value,
              onChanged: (val) => isAnnual.value = val,
            ),
            SizedBox(height: 20.h),
            ElevatedButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                Navigator.of(context).pop();
                await onSave(
                  title: title,
                  targetDate: selectedDate.value,
                  isRecurringAnnual: isAnnual.value,
                  iconEmoji: selectedEmoji.value,
                  note: '',
                );
              },
              child: const Text('Save Couple Milestone'),
            ),
          ],
        ),
      ),
    );
  }
}
