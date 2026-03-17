import 'dart:convert';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/common/ui/custom_keyboard_hide.dart';
import 'package:spensr/config/api_config.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/category/components/select_emoij.dart';
import 'package:spensr/screen/text_transaction/components/transaction_text_field.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/services/token_service.dart';
import 'package:stacked/stacked.dart';

class AddCategoryViewModel extends BaseViewModel {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController emojiController = TextEditingController();
  final FocusNode titleFocusNode = FocusNode();
  final FocusNode emojiFocusNode = FocusNode();

  static final String _baseUrl = ApiConfig.baseUrl+'/api'; // Base URL for API calls

  bool _canAddCategory = false;
  bool get canAddCategory => _canAddCategory;

  void updateCanAddCategory() {
    _canAddCategory = titleController.text.trim().isNotEmpty && 
                      emojiController.text.trim().isNotEmpty;
    notifyListeners();
  }

  Future<void> onSaveCategoryPressed(BuildContext context) async {
    if (!canAddCategory) return;

    setBusy(true);
    try {
      final String? userEmail = await TokenService.getUserEmail();
      
      final response = await http.post(
        Uri.parse('$_baseUrl/categories'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': userEmail,
          'title': titleController.text.trim(),
          'emoji': emojiController.text.trim(), 
        }),
      );

      // Check the terminal for this output!
      debugPrint("Add Category Status: ${response.statusCode}");
      debugPrint("Add Category Body: ${response.body}");

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (context.mounted) {
          // Returning 'true' tells the previous screen to refresh
          Navigator.pop(context, true); 
        }
      } else {
        debugPrint("Backend rejected the save: ${response.body}");
      }
    } catch (e) {
      debugPrint("Network Error: $e");
    } finally {
      setBusy(false);
    }
  }

  void onCancelPressed(BuildContext context) {
    Navigator.pop(context);
  }

  @override
  void dispose() {
    titleController.dispose();
    emojiController.dispose();
    titleFocusNode.dispose();
    emojiFocusNode.dispose();
    super.dispose();
  }
}
@RoutePage()
class AddNewCategories extends StatelessWidget {
  const AddNewCategories({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AddCategoryViewModel>.reactive(
      viewModelBuilder: () => AddCategoryViewModel(),
      builder: (context, model, child) {
        return Material(
          color: Colors.transparent,
          child: CustomKeyboardHide(
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              constraints: BoxConstraints(
                maxHeight: heightFactor(context, factor: 0.9),
              ),
              decoration: BoxDecoration(
                color: AppColors.of(context).tileBG,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SingleChildScrollView(
                padding: lPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle Bar
                    Container(
                      height: 4,
                      width: widthFactor(context) * 0.15,
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).secondaryGrey,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    xlHSpan,
                    Text(
                      LocalizedStrings.addCategory,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.of(context).secondaryGrey,
                      ),
                    ),
                    xlHSpan,
                    TransactionTextField(
                      labelText: LocalizedStrings.title,
                      hintText: LocalizedStrings.enterTitleHere,
                      focusNode: model.titleFocusNode,
                      controller: model.titleController,
                      onChanged: (_) => model.updateCanAddCategory(),
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                    ),
                    lHSpan,
                    SelectEmoji(
                      controller: model.emojiController,
                      focusNode: model.emojiFocusNode,
                      onChanged: (_) => model.updateCanAddCategory(),
                    ),
                    xlHSpan,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        CustomOutlinedButton(
                          disabledColor: AppColors.of(context).secondaryBG,
                          borderRadius: 30,
                          onPressed: () => model.onCancelPressed(context),
                          buttonLabel: LocalizedStrings.cancel,
                        ),
                        mWSpan,
                        CustomGradientButton(
                          disabledColor: AppColors.of(context).secondaryBG,
                          borderRadius: 30,
                          onPressed: model.canAddCategory
                              ? () => model.onSaveCategoryPressed(context)
                              : null,
                          buttonLabel: LocalizedStrings.save,
                          busy: model.isBusy,
                        ),
                      ],
                    ),
                    sHSpan,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Layout Helpers
double heightFactor(BuildContext context, {double factor = 1.0}) => MediaQuery.of(context).size.height * factor;
double widthFactor(BuildContext context) => MediaQuery.of(context).size.width;
const EdgeInsets lPadding = EdgeInsets.all(20.0);
const SizedBox xlHSpan = SizedBox(height: 20.0);
const SizedBox lHSpan = SizedBox(height: 16.0);
const SizedBox mWSpan = SizedBox(width: 10.0);
const SizedBox sHSpan = SizedBox(height: 12.0);

class UserDataService {
  bool get isLoggedIn => false; 
}

