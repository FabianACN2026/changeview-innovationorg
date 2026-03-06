# Loan Momentum -- Release Notes

## Version 1.0.0 (Initial Release)

**Release Date**: 2026-02-26
**API Version**: 65.0
**nCino Dependency**: LLC_BI version 2.4045+

---

## Overview

Loan Momentum v1.0.0 is the initial release of the AI-powered loan portfolio analysis and comparison tool built for the nCino platform on Salesforce. This release delivers a complete solution for comparing baseline vs. proposed loan facilities, running AI-driven analysis, and generating professional PDF reports.

---

## Features

### Loan Comparison Engine
- **Baseline Capture**: Automatic snapshotting of loan facility data at key lifecycle events via the `ProductPackageBaselineCaptureTrigger` on `LLC_BI__Product_Package__c`.
- **Side-by-Side Comparison**: Visual comparison of baseline vs. proposed terms across all configured loan attributes.
- **Child Loan Support**: Comparison of individual child loan facilities within a Product Package.
- **Change Highlighting**: Visual indicators for fields that differ between baseline and proposed values.

### AI-Powered Analysis
- **Multiple Analysis Types**: Six analysis templates out of the box:
  - Metrics Dashboard
  - Risk Analysis
  - Comparison Summary
  - Executive Report
  - Compliance Check
  - Anomaly Detection
- **Dual Provider Support**: Integration with both OpenAI and Azure OpenAI, configurable per organization.
- **Model Selection**: Support for GPT-4 Turbo, GPT-4, and GPT-3.5 Turbo models.
- **Configurable Prompts**: Administrator-managed prompt templates with adjustable parameters (temperature, max tokens, data detail level, response format).
- **Interactive AI Chat**: Conversational interface for follow-up questions on loan data with full audit trail.
- **Cost Tracking**: Per-analysis cost and token usage tracking on `AI_Analysis_Result__c`.

### Reporting
- **Loan Comparison Print Page**: Visualforce-based print-ready report for loan comparison data.
- **AI Analysis Print Page**: Visualforce-based print-ready report for AI analysis results.
- **PDF Export**: Browser-based PDF generation via print dialog.

### Administration
- **Configuration Management**: JSON-based application configuration with automatic split/merge for large payloads across `ConfigJson__c` and `ConfigJson2__c`.
- **Admin Dashboard**: LWC-based admin component for configuration management.
- **Permission Set Model**: Two-tier permission model (Configuration and View Only).
- **Precompute Engine**: Batch Apex job for background precomputation of comparison data with scheduling support.

### Performance
- **Caching Layer**: Dedicated `Loan_Momentum_Cache__c` object for precomputed comparison payloads.
- **Cache Types**: LOAN_COMPARISON, BASELINE_VALUES, and CHILD_LOANS cache strategies.
- **Cache Expiry**: Time-based cache expiration via `Expires_At__c`.
- **Queueable Processing**: Asynchronous baseline capture via `LoanMomentumBaselineCaptureQueueable`.

---

## Component Inventory

### Apex Classes (15)

| Category | Classes |
|---|---|
| **Controllers** | LoanMomentumRuntimeController, LoanMomentumConfigController, LoanMomentumPrintController, LoanMomentumAIController, LoanMomentumAIAnalysisPrintController |
| **Services** | LoanMomentumAIService, LoanMomentumCacheService |
| **Async** | LoanMomentumBaselineCaptureQueueable, LoanMomentumPrecomputeJob, LoanMomentumPrecomputeInvoker |
| **Actions** | LoanMomentumBaselineCaptureAction |
| **Test** | LoanMomentumAIServiceTest, LoanMomentumPrintControllerTest, TestDataFactory, TestDataFactoryTest |

### LWC Components (7)

| Component | Purpose | Exposed |
|---|---|---|
| loanMomentumView | Main comparison view | Yes |
| loanMomentumAIAnalysis | AI analysis panel | Yes |
| loanMomentumAIChat | Interactive AI chat | Yes |
| loanMomentumPrint | Print/PDF component | Yes |
| loanMomentumAdmin | Admin configuration | Yes |
| loanMomentumUI | UI wrapper | Yes |
| loanMomentumAIPrompts | Prompt management (internal) | No |

### Visualforce Pages (2)

| Page | Purpose |
|---|---|
| LoanMomentumPrintPage | Loan comparison PDF output |
| LoanMomentumAIAnalysisPrintPage | AI analysis PDF output |

### Triggers (1)

| Trigger | Object | Purpose |
|---|---|---|
| ProductPackageBaselineCaptureTrigger | LLC_BI__Product_Package__c | Baseline data capture |

### Custom Objects (5)

| Object | Fields | Purpose |
|---|---|---|
| AI_Analysis_Result__c | 10 | AI analysis output and audit records |
| AI_Configuration__c | 4 | AI provider settings |
| AI_Prompt_Template__c | 11 | Configurable prompt templates |
| Loan_Momentum_Cache__c | 9 | Precomputed comparison cache |
| Loan_Momentum_Config__c | 2 | Application configuration |

### Permission Sets (2)

| Permission Set | Purpose |
|---|---|
| Loan Momentum Configuration | Full admin access |
| Loan Momentum View Only | Read-only user access |

---

## Security Enhancements

- **Encrypted API Key Storage**: AI provider API keys stored using Salesforce `EncryptedText` field type with full asterisk masking (AES-256 at rest).
- **Permission-Based Access Control**: Two-tier permission set model with explicit Apex class access grants.
- **Sharing Model Enforcement**: Apex controllers use `with sharing` to respect organization sharing rules.
- **Secure External Callouts**: All AI provider communications over HTTPS/TLS 1.2+.
- **Data Minimization**: Configurable Data Detail Level on prompt templates to control what data is transmitted to AI providers.
- **Audit Trail**: Complete history of all AI interactions via `AI_Analysis_Result__c` with timestamp, cost, and token tracking.

---

## Known Limitations

For the full list of known limitations, see [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md).

Key limitations in this release:

1. **nCino Dependency**: Requires nCino (`LLC_BI`) package version 2.4045 or later. Loan Momentum cannot function without nCino.
2. **Lightning Experience Only**: Salesforce Classic is not supported.
3. **Cache Payload Size**: Maximum 131,072 characters per cache record (Salesforce Long Text Area limit).
4. **Batch Job Size**: Precompute job processes up to 5 loans per batch execution.
5. **AI Provider Token Limits**: AI responses are bounded by the model's context window and the configured Max Tokens value.
6. **API Version Inconsistencies**: Some components are on API versions below 65.0 (see API_VERSION_REPORT.md). These should be updated before packaging.
7. **Phantom Permission Set Reference**: Both permission sets reference `LoanMomentumActions` which does not exist in source (see PERMISSION_SET_REVIEW.md).

---

## Installation Notes

### Prerequisites
- Salesforce Enterprise, Unlimited, or Performance Edition
- Lightning Experience enabled
- nCino (`LLC_BI`) package v2.4045+ installed
- Remote Site Settings configured for AI provider endpoint

### Installation Steps
1. Install the package from AppExchange or deploy from source.
2. Assign permission sets to users.
3. Create an AI Configuration record with provider credentials.
4. Create or verify prompt templates.
5. Add LWC components to Product Package record pages via Lightning App Builder.
6. (Optional) Schedule the precompute batch job.

### Post-Installation Verification
1. Navigate to a Product Package record and confirm components render.
2. Run a test AI analysis and verify the result record is created.
3. Test the print pages for both comparison and AI analysis.

---

## Upgrade Path

This is the initial release. Future versions will include:

- Additional AI model support (Claude, Gemini)
- Enhanced visualization and charting
- Direct email integration for PDF reports
- Custom permission-based feature gating
- Bulk analysis capabilities
- Salesforce Flow integration for automated analysis workflows

---

## Support

For issues, questions, or feature requests, contact your Salesforce administrator or the Loan Momentum development team.
