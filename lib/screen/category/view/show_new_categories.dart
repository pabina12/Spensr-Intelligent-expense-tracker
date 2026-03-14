import 'package:flutter/material.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:stacked/stacked.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/common/ui/custom_keyboard_hide.dart';
// Ensure these paths match your project structure
// import 'package:spensr/viewmodels/add_transaction_viewmodel.dart'; 

class ShowCategoriesScreen extends StatelessWidget {
  const ShowCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Using AddTransactionViewModel since it contains fetchCategories()
    return ViewModelBuilder<AddTransactionViewModel>.reactive(
      viewModelBuilder: () => AddTransactionViewModel(),
      onViewModelReady: (model) => model.fetchCategories(),
      builder: (context, model, child) {
        return CustomKeyboardHide(
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 30,
              right: 30,
            ),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              color: AppColors.of(context).tileBG,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  // Handle Bar
                  Container(
                    height: 4,
                    width: 60,
                    decoration: BoxDecoration(
                      color: AppColors.of(context).secondaryGrey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  if (model.isBusy)
                    const Center(child: CircularProgressIndicator())
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 0.9,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: model.categories.length,
                      itemBuilder: (context, index) {
                        final category = model.categories[index];
                        return GestureDetector(
                          onTap: () {
                            model.selectCategory(category.title ?? "");
                            Navigator.pop(context);
                          },
                          child: Column(
                            children: [
                              Container(
                                height: 60,
                                width: 60,
                                decoration: BoxDecoration(
                                  color: model.selectedCategory == category.title
                                      ? AppColors.of(context).primary
                                      : AppColors.of(context).secondaryBG,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    category.emoji ?? '📁',
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                category.title ?? '',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.of(context).primaryText,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}