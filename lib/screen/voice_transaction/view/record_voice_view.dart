import 'dart:ffi';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/common/ui/custom_gradient_button.dart';
import 'package:spensr/common/ui/custom_loader.dart';
import 'package:spensr/common/ui/custom_scaffold.dart';
import 'package:spensr/common/ui/custom_ui_helper.dart';
import 'package:spensr/localization/localized_strings.dart';
import 'package:spensr/screen/text_transaction/view/add_transaction_view.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:spensr/screen/text_transaction/viewmodel/get_transaction_view_model.dart';
import 'package:spensr/screen/voice_transaction/components/model_download_widget.dart';
import 'package:spensr/screen/voice_transaction/components/voice_listening_indicator.dart';
import 'package:spensr/screen/voice_transaction/viewmodel/record_voice_view_model.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:stacked/stacked.dart';

@RoutePage()
class RecordVoiceView extends StatelessWidget {
  final VoidCallback? onAdded;

  const RecordVoiceView({super.key, this.onAdded});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<RecordVoiceViewModel>.reactive(
      viewModelBuilder: () => RecordVoiceViewModel(),
      onViewModelReady: (model) => model.initialize(),
      builder: (context, model, child) {
        return CustomScaffold(
          title: null,
          body: Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {
                TransactionPage.showAddTransactionModal(
                  context,
                  AddTransactionViewModel()..fetchCategories(),
                  GetTransactionViewModel(),
                );
              },
              backgroundColor: AppColors.of(context).primary,
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text("Add"),
            ),
            body: Container(
              padding: const EdgeInsets.only(bottom: 100),
              width: double.infinity,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildBody(context, model),
              ),
            ),
          ),
          backgroundColor: Colors.transparent,
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, RecordVoiceViewModel model) {
    switch (model.state) {
      case VoiceState.idle:
        return _buildIdleState(context, model);
      case VoiceState.listening:
        return _buildListeningState(context, model);
      case VoiceState.processing:
        return _buildProcessingState(context);
      case VoiceState.error:
        return _buildErrorState(context, model);
      case VoiceState.complete:
        return _buildCompleteState(context, model);
    }
  }

  Widget _buildCompleteState(BuildContext context, RecordVoiceViewModel model) {
    final transaction = model.extraction;

    if (transaction == null) return _buildIdleState(context, model);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GetTransactionViewModel()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => AddTransactionViewModel(
            description: transaction.title,
            amount: transaction.amount,
            category: transaction.categoryTitle,
            isIncome: transaction.isIncome,
          )..fetchCategories(),
        ),
      ],
      child: Consumer2<GetTransactionViewModel, AddTransactionViewModel>(
        builder: (context, getViewModel, addViewModel, child) {
          return Column(
            key: const ValueKey('complete'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("You said: ${model.finalText}"),
              const Divider(height: 24),
              Text("Amount: \$${transaction.amount?.toStringAsFixed(2) ?? ''}"),
              Text("Title: ${transaction.title ?? ''}"),
              if (transaction.categoryTitle != null)
                Text("Category: ${transaction.categoryTitle ?? ''}"),
              Text(
                "Type: ${transaction.isIncome == true ? 'Income' : 'Expense'}",
              ),
              const Divider(height: 24),
              CustomGradientButton(
                buttonLabel: "Add Transaction",
                onPressed: () {
                  model.changeState(VoiceState.idle);

                  TransactionPage.showAddTransactionModal(
                    context,
                    addViewModel,
                    getViewModel,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildIdleState(BuildContext context, RecordVoiceViewModel model) {
    return Column(
      key: const ValueKey('idle'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        VoiceListeningIndicator(isListening: false, onTap: model.onMicPressed),
        xlHSpan,
        Text("Tap to Speak", style: titleMediumB(context)),
        sHSpan,
        Padding(
          padding: xlXPadding,
          child: Text(
            "Try saying: 'I spent \$10 on groceries'",
            style: bodySmall(context)?.copyWith(
              color: AppColors.of(context).primaryText.withValues(alpha: 0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        xlHSpan,
        ModelDownloadWidget(
          isModelLoaded: model.isModelLoaded,
          isDownloading: model.isDownloading,
          downloadProgress: model.downloadProgress,
          onDownload: model.downloadAiModel,
        ),
        const Spacer(flex: 3),
      ],
    );
  }

  Widget _buildListeningState(
    BuildContext context,
    RecordVoiceViewModel model,
  ) {
    return Column(
      key: const ValueKey('listening'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        if (model.partialText.isNotEmpty) ...[
          Padding(
            padding: xlXPadding,
            child: Text(
              model.partialText,
              style: titleMedium(context)?.copyWith(
                color: AppColors.of(context).primaryText.withValues(alpha: 0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          xlHSpan,
        ],
        VoiceListeningIndicator(isListening: true, onTap: model.onMicPressed),
        xlHSpan,
        Text(
          "Listening",
          style: titleMediumB(
            context,
          )?.copyWith(color: const Color(0xFF5DADF6)),
        ),
        sHSpan,
        Text(
          "Tap to Stop",
          style: bodySmall(context)?.copyWith(
            color: AppColors.of(context).primaryText.withValues(alpha: 0.5),
          ),
        ),
        const Spacer(flex: 3),
      ],
    );
  }

  Widget _buildProcessingState(BuildContext context) {
    return Column(
      key: const ValueKey('processing'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        CustomLoader.minimal(),
        lHSpan,
        Text(
          "Processing Voice",
          style: bodyMedium(context)?.copyWith(
            color: AppColors.of(context).primaryText.withValues(alpha: 0.7),
          ),
        ),
        const Spacer(flex: 3),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, RecordVoiceViewModel model) {
    return Column(
      key: const ValueKey('error'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        Icon(
          Icons.error_outline_rounded,
          size: 64,
          color: AppColors.of(context).orangeText,
        ),
        lHSpan,
        Padding(
          padding: xlXPadding,
          child: Text(
            model.errorMessage ?? LocalizedStrings.somethingWentWrong,
            style: bodyMedium(context),
            textAlign: TextAlign.center,
          ),
        ),
        xlHSpan,
        GestureDetector(
          onTap: model.reset,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF2FD3E8),
                  Color(0xFF5DADF6),
                  Color(0xFF98A1FD),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Text(
              "Try Again",
              style: bodyMediumB(context)?.copyWith(color: Colors.white),
            ),
          ),
        ),
        const Spacer(flex: 3),
      ],
    );
  }
}
