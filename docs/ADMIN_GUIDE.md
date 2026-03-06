# Loan Momentum -- Administrator Guide

**Version**: 1.0.0
**Last Updated**: 2026-02-26
**Audience**: Salesforce Administrators, nCino Platform Administrators

---

## Table of Contents

1. [Overview](#1-overview)
2. [Prerequisites and System Requirements](#2-prerequisites-and-system-requirements)
3. [Installation](#3-installation)
4. [Post-Installation Configuration](#4-post-installation-configuration)
5. [Permission Set Assignment](#5-permission-set-assignment)
6. [Custom Object Configuration](#6-custom-object-configuration)
7. [AI Provider Setup](#7-ai-provider-setup)
8. [Prompt Template Management](#8-prompt-template-management)
9. [Cache Management](#9-cache-management)
10. [Lightning Page Configuration](#10-lightning-page-configuration)
11. [Monitoring and Maintenance](#11-monitoring-and-maintenance)
12. [Troubleshooting](#12-troubleshooting)
13. [Appendix: Component Reference](#13-appendix-component-reference)

---

## 1. Overview

Loan Momentum is an enterprise Salesforce application built for the nCino platform that provides AI-powered loan portfolio analysis and comparison. It enables relationship managers and credit analysts to compare existing (baseline) loan facilities against proposed modifications, run AI-driven analysis, and generate professional PDF reports.

### Key Capabilities

- **Loan Comparison**: Side-by-side comparison of baseline vs. proposed loan facility terms
- **AI Analysis**: Integration with OpenAI and Azure OpenAI for automated risk, financial, compliance, and operational analysis
- **PDF Reporting**: Visualforce-based print pages for loan comparison and AI analysis reports
- **Baseline Capture**: Automatic snapshotting of loan data at key lifecycle events via triggers
- **Configurable Prompts**: Administrator-managed AI prompt templates with customizable parameters
- **Precomputed Caching**: Background batch processing for performance optimization

---

## 2. Prerequisites and System Requirements

### Platform Requirements

| Requirement | Details |
|---|---|
| **Salesforce Edition** | Enterprise, Unlimited, or Performance Edition |
| **Lightning Experience** | Required (Classic is not supported) |
| **nCino (LLC_BI)** | Required -- Package depends on `LLC_BI__Product_Package__c` and related objects |
| **nCino Package Version** | 2.4045 or later |
| **API Version** | 65.0 (Salesforce API) |
| **Browser** | Latest versions of Chrome, Firefox, Safari, or Edge |

### Salesforce Limits Awareness

| Limit | Loan Momentum Usage |
|---|---|
| **Callouts per transaction** | AI analysis uses HTTP callouts to OpenAI/Azure (counted against 100-callout limit) |
| **Long Text Area** | Cache payloads use up to 131,072 characters per record |
| **Asynchronous Apex** | Precompute jobs use Queueable and Schedulable Apex |

### External Service Requirements

| Service | Purpose | Required For |
|---|---|---|
| OpenAI API | GPT-4/GPT-3.5 analysis | AI Analysis features (if using OpenAI provider) |
| Azure OpenAI | GPT model hosting | AI Analysis features (if using Azure provider) |

### Network Requirements

Ensure the following endpoints are whitelisted in **Setup > Remote Site Settings** or **Named Credentials**:

- `https://api.openai.com` (OpenAI provider)
- `https://<your-resource>.openai.azure.com` (Azure provider)

---

## 3. Installation

### From AppExchange (Managed Package)

1. Navigate to the Loan Momentum listing on Salesforce AppExchange.
2. Click **Get It Now**.
3. Select the target org (Production or Sandbox).
4. Choose **Install for Admins Only** (recommended for initial installation).
5. If prompted, approve third-party access for OpenAI/Azure endpoints.
6. Wait for the installation email confirmation.

### From Source (Development/Staging)

```bash
# Authenticate to the target org
sf org login web --alias target-org

# Deploy the source
sf project deploy start --source-dir force-app --target-org target-org

# Run tests to verify deployment
sf apex run test --target-org target-org --test-level RunLocalTests --wait 10
```

### Post-Installation Verification

After installation, verify the following:

1. Navigate to **Setup > Installed Packages** and confirm "Loan Momentum" is listed.
2. Navigate to **Setup > Custom Objects** and verify the following objects exist:
   - AI Analysis Result
   - AI Configuration
   - AI Prompt Template
   - Loan Momentum Cache
   - Loan Momentum Config
3. Navigate to **Setup > Apex Classes** and verify 15 classes are present (search "LoanMomentum").
4. Navigate to **Setup > Permission Sets** and confirm both permission sets are available.

---

## 4. Post-Installation Configuration

### 4.1 Remote Site Settings

If not using Named Credentials, add Remote Site Settings:

1. Navigate to **Setup > Remote Site Settings**.
2. Click **New Remote Site**.
3. For OpenAI:
   - **Name**: `OpenAI_API`
   - **URL**: `https://api.openai.com`
   - **Active**: Checked
4. For Azure OpenAI (if applicable):
   - **Name**: `Azure_OpenAI`
   - **URL**: `https://<your-resource>.openai.azure.com`
   - **Active**: Checked

### 4.2 Application Configuration Record

Create the initial configuration:

1. Navigate to the **Loan Momentum Config** tab (or use the App Launcher to search for it).
2. Click **New**.
3. The record will auto-generate a name (format: `LMC-000001`).
4. In the **ConfigJson__c** field, enter the base configuration JSON. A sample:

```json
{
  "version": "1.0",
  "display": {
    "defaultView": "comparison",
    "pageSize": 25,
    "showBaseline": true
  },
  "features": {
    "aiAnalysis": true,
    "pdfExport": true,
    "baselineCapture": true,
    "precompute": true
  }
}
```

5. Save the record.

> **Note**: If the configuration exceeds the character limit of `ConfigJson__c`, overflow content is stored in `ConfigJson2__c`. The application handles this split/merge automatically.

---

## 5. Permission Set Assignment

### Available Permission Sets

| Permission Set | Target Audience | Access Level |
|---|---|---|
| **Loan Momentum Configuration** | System Administrators, App Administrators | Full CRUD on config objects, all Apex classes, all VF pages, AI execution, batch job management |
| **Loan Momentum View Only** | Relationship Managers, Credit Analysts, Auditors | View comparison data, print reports, view AI analysis results |

### Assignment Steps

1. Navigate to **Setup > Permission Sets**.
2. Click on the desired permission set (e.g., "Loan Momentum Configuration").
3. Click **Manage Assignments**.
4. Click **Add Assignment**.
5. Select the users who need this access level.
6. Click **Assign**.

### Recommended Assignment Strategy

| Role | Permission Set | Rationale |
|---|---|---|
| Salesforce Admin | Loan Momentum Configuration | Full system management |
| nCino Admin | Loan Momentum Configuration | AI prompt and config management |
| Relationship Manager | Loan Momentum View Only | View comparisons and reports |
| Credit Analyst | Loan Momentum View Only | Analyze loan portfolios |
| Auditor | Loan Momentum View Only | Review reports and AI analyses |
| IT Security | Neither (use profile-level access) | Security review access via profiles |

---

## 6. Custom Object Configuration

### Object Overview

| Object | API Name | Purpose | Admin Tasks |
|---|---|---|---|
| AI Analysis Result | `AI_Analysis_Result__c` | Stores AI analysis outputs, costs, and tokens used | Monitor, purge old records |
| AI Configuration | `AI_Configuration__c` | Stores AI provider settings (API keys, endpoints) | Initial setup, key rotation |
| AI Prompt Template | `AI_Prompt_Template__c` | Stores configurable AI prompt templates | Create/edit templates |
| Loan Momentum Cache | `Loan_Momentum_Cache__c` | Caches precomputed comparison data | Monitor, clear stale cache |
| Loan Momentum Config | `Loan_Momentum_Config__c` | Application-wide configuration JSON | Initial setup, feature toggles |

### Data Relationships

```
LLC_BI__Product_Package__c (nCino)
    |
    +-- AI_Analysis_Result__c (Lookup: Product_Package__c)
    |
    +-- Loan_Momentum_Cache__c (Lookup: Product_Package__c)

AI_Prompt_Template__c (standalone)
AI_Configuration__c (standalone, singleton)
Loan_Momentum_Config__c (standalone, singleton)
```

---

## 7. AI Provider Setup

### 7.1 Create an AI Configuration Record

1. Navigate to the **AI Configuration** tab.
2. Click **New**.
3. Enter a descriptive **Configuration Name** (e.g., "Production OpenAI" or "Azure GPT-4").
4. Complete the following fields:

| Field | OpenAI Setup | Azure OpenAI Setup |
|---|---|---|
| **Provider** | Select "OpenAI" | Select "Azure OpenAI" |
| **API Key** | Enter your OpenAI API key | Enter your Azure API key |
| **Azure Endpoint** | Leave blank | Enter endpoint URL (e.g., `https://myorg.openai.azure.com`) |
| **Azure Deployment Name** | Leave blank | Enter the model deployment name |

5. Save the record.

> **Security Note**: The API Key field uses Salesforce's `EncryptedText` field type. The value is masked with asterisks after saving and is encrypted at rest using Salesforce Shield-compatible encryption. Only users with field-level security access can view or edit this field.

### 7.2 Testing the Connection

After configuration:
1. Navigate to a Product Package record.
2. Open the Loan Momentum AI Analysis component.
3. Run a test analysis to verify connectivity.
4. Check the AI Analysis Result record for status ("Completed" or "Failed").

---

## 8. Prompt Template Management

### Creating a Prompt Template

1. Navigate to the **AI Prompt Template** tab.
2. Click **New**.
3. Complete the fields:

| Field | Description | Example |
|---|---|---|
| **Template Name** | Descriptive name | "Portfolio Risk Analysis v1" |
| **Template Type** | Analysis category | Metrics Dashboard, Risk Analysis, Comparison Summary, Executive Report, Compliance Check, or Anomaly Detection |
| **Category** | Business domain | Risk, Financial, Operational, or Compliance |
| **Model** | AI model to use | GPT-4 Turbo (recommended), GPT-4, or GPT-3.5 Turbo |
| **Temperature** | Creativity level (0.0-2.0) | 0.3 (recommended for analytical outputs) |
| **Max Tokens** | Response length limit | 2000 (default) |
| **System Prompt** | Instructions for AI behavior | "You are a senior credit analyst..." |
| **User Prompt** | Template with placeholders | "Analyze the following loan data: {loanData}" |
| **Active** | Enable/disable template | Checked |
| **Response Format** | Expected output format | JSON, Markdown, or Plain Text |
| **Data Detail Level** | Data granularity sent to AI | Summary, Detailed, or Full |
| **Expected Cost Per Call** | Budget tracking | 0.05 |

### Template Best Practices

- Use low temperature values (0.1-0.4) for consistent, factual analysis.
- Set appropriate Max Tokens to control costs (GPT-4 Turbo charges per token).
- Include structured output instructions in the System Prompt (e.g., "Return your analysis as a JSON object with keys: summary, risks, recommendations").
- Test templates in a sandbox before activating in production.
- Maintain version history by creating new templates rather than editing active ones.

---

## 9. Cache Management

### How Caching Works

Loan Momentum uses the `Loan_Momentum_Cache__c` object to store precomputed comparison data for performance optimization. Cache types include:

| Cache Type | Description | Triggered By |
|---|---|---|
| `LOAN_COMPARISON` | Precomputed loan comparison JSON | Precompute batch job |
| `BASELINE_VALUES` | Captured baseline loan snapshots | Trigger on Product Package |
| `CHILD_LOANS` | Child loan facility data | Precompute batch job |

### Cache Maintenance Tasks

**Clear Stale Cache**:
1. Navigate to the **Loan Momentum Cache** tab.
2. Create a list view filtering on `Expires_At__c < TODAY`.
3. Select stale records and delete them.

**Monitor Cache Health**:
- Check the `Status__c` field for failed cache builds.
- Review `Error_Message__c` for any build failures.
- Monitor `Built_By_Engine_Version__c` to ensure cache was built by the current version.

**Cache Payload Limits**:
- Each cache record can store up to 131,072 characters in `Cache_Payload__c`.
- If a payload exceeds this limit, the cache build will fail. Monitor the `Error_Message__c` field.

---

## 10. Lightning Page Configuration

### Adding Components to Record Pages

Loan Momentum LWC components can be added to Lightning Record Pages:

1. Navigate to a **Product Package** record page.
2. Click the gear icon and select **Edit Page** (Lightning App Builder).
3. From the component panel, drag and drop the desired Loan Momentum component:

| Component | Target Pages | Purpose |
|---|---|---|
| **loanMomentumView** | Record Page, App Page | Main comparison view |
| **loanMomentumAIAnalysis** | Record Page, App Page | AI analysis panel |
| **loanMomentumAIChat** | Record Page, App Page | Interactive AI chat |
| **loanMomentumPrint** | Record Page, App Page | Print/PDF component (Dev Mode available) |
| **loanMomentumAdmin** | App Page, Home Page | Admin configuration panel |
| **loanMomentumUI** | App Page, Home Page, Record Page | Main UI wrapper |
| **loanMomentumAIPrompts** | (Internal) | Prompt template management (not exposed) |

4. Configure component properties as needed (e.g., Record Id is auto-populated on Record Pages).
5. Click **Save** and **Activate** the page.

### Component Target Configurations

| Component | lightning__RecordPage | lightning__AppPage | lightning__HomePage |
|---|---|---|---|
| loanMomentumView | Yes | Yes | -- |
| loanMomentumAIAnalysis | Yes (recordId) | Yes | -- |
| loanMomentumAIChat | Yes (recordId) | Yes | -- |
| loanMomentumPrint | Yes (LLC_BI__Product_Package__c) | Yes (devMode) | -- |
| loanMomentumAdmin | -- | Yes | Yes |
| loanMomentumUI | Yes | Yes | Yes |

> **Note**: The `loanMomentumPrint` component includes a "Dev Mode" property on App Pages that loads mock data for testing purposes. Ensure this is set to `false` in production.

---

## 11. Monitoring and Maintenance

### Regular Maintenance Tasks

| Task | Frequency | Steps |
|---|---|---|
| Clear expired cache records | Weekly | Delete `Loan_Momentum_Cache__c` records where `Expires_At__c < TODAY` |
| Review AI analysis costs | Monthly | Run report on `AI_Analysis_Result__c` summing `Cost__c` |
| Rotate API keys | Quarterly | Update `API_Key__c` on `AI_Configuration__c` |
| Verify prompt templates | Quarterly | Review active templates for relevance and accuracy |
| Check precompute job status | Weekly | Monitor `Loan_Momentum_Cache__c` for failed builds |
| Review API version compatibility | Each Salesforce release | Verify 65.0 compatibility with new release |

### Monitoring AI Usage

Create a Salesforce report on the `AI_Analysis_Result__c` object:

- **Group by**: Analysis_Date__c (by month)
- **Sum**: Cost__c, Tokens_Used__c
- **Filter**: Status__c = "Completed"

This provides visibility into AI API consumption and costs.

### Precompute Batch Job

The `LoanMomentumPrecomputeJob` class runs as a batch Apex job that precomputes comparison data for up to 5 loans per execution.

To schedule the precompute job:
```
// Execute in Developer Console (Execute Anonymous)
String cronExp = '0 0 2 * * ?'; // Run daily at 2 AM
System.schedule('Loan Momentum Precompute', cronExp, new LoanMomentumPrecomputeInvoker());
```

---

## 12. Troubleshooting

### Common Issues

#### Issue: "Insufficient Privileges" Error

**Symptoms**: Users see an access error when opening Loan Momentum components.

**Resolution**:
1. Verify the user has the correct permission set assigned (Configuration or View Only).
2. Check that the user's profile grants access to the `LLC_BI__Product_Package__c` object (nCino permission).
3. Verify the Lightning page component is activated for the user's profile or app.

#### Issue: AI Analysis Returns "Failed" Status

**Symptoms**: AI Analysis Result records have Status = "Failed" and Error_Message populated.

**Resolution**:
1. Check the `Error_Message__c` field on the AI Analysis Result record.
2. Common causes:
   - **Invalid API Key**: Verify the key in AI Configuration is correct and not expired.
   - **Endpoint unreachable**: Check Remote Site Settings and network firewall rules.
   - **Token limit exceeded**: The prompt + data may exceed the model's context window. Reduce the Data Detail Level on the prompt template.
   - **Rate limiting**: OpenAI/Azure may throttle requests. Wait and retry.

#### Issue: Cache Payload Exceeds 131,072 Characters

**Symptoms**: Cache records have Status = "Failed" or data appears truncated.

**Resolution**:
1. This is a Salesforce Long Text Area field limit.
2. Reduce the number of loans processed per batch (currently 5 per execution).
3. Consider filtering out non-essential fields from the cached payload.
4. Review the configuration for data detail level settings.

#### Issue: Baseline Capture Not Triggering

**Symptoms**: No baseline data appears in comparisons after Product Package changes.

**Resolution**:
1. Verify the `ProductPackageBaselineCaptureTrigger` is active in **Setup > Apex Triggers**.
2. Check that the trigger fires on the expected DML event (update on `LLC_BI__Product_Package__c`).
3. Review debug logs for the trigger execution.

#### Issue: Print/PDF Page Renders Incorrectly

**Symptoms**: Visualforce print pages show missing data or broken layout.

**Resolution**:
1. Ensure the user has access to both VF pages (`LoanMomentumPrintPage`, `LoanMomentumAIAnalysisPrintPage`).
2. Verify cache data exists for the Product Package (check `Loan_Momentum_Cache__c`).
3. Clear the browser cache and retry.
4. Check that the Product Package record has valid loan data populated.

#### Issue: Components Not Visible on Record Page

**Symptoms**: Loan Momentum components do not appear on the Product Package record page.

**Resolution**:
1. Verify the page layout is a Lightning Record Page (not Classic).
2. Edit the Lightning page and confirm Loan Momentum components are added.
3. Verify the page is activated for the user's profile or as the org default.
4. Check that `isExposed` is `true` in the component's `.js-meta.xml` file.

---

## 13. Appendix: Component Reference

### Apex Classes

| Class | Type | Description |
|---|---|---|
| LoanMomentumRuntimeController | Controller | Main runtime data controller (AuraEnabled methods) |
| LoanMomentumConfigController | Controller | Configuration management controller |
| LoanMomentumPrintController | Controller | VF print page data controller |
| LoanMomentumAIController | Controller | AI analysis operations controller |
| LoanMomentumAIService | Service | AI provider integration service (OpenAI/Azure callouts) |
| LoanMomentumAIAnalysisPrintController | Controller | VF AI analysis print page controller |
| LoanMomentumCacheService | Service | Cache read/write operations |
| LoanMomentumBaselineCaptureAction | Invocable Action | Invocable action for baseline data capture |
| LoanMomentumBaselineCaptureQueueable | Queueable | Async baseline capture processing |
| LoanMomentumPrecomputeJob | Batchable | Batch job for precomputing comparison data |
| LoanMomentumPrecomputeInvoker | Schedulable | Scheduler for precompute batch jobs |
| LoanMomentumAIServiceTest | Test | Test class for AI Service |
| LoanMomentumPrintControllerTest | Test | Test class for Print Controller |
| TestDataFactory | Test | Shared test data factory |
| TestDataFactoryTest | Test | Test class for the test data factory |

### LWC Components

| Component | Exposed | Targets | Description |
|---|---|---|---|
| loanMomentumView | Yes | RecordPage, AppPage | Main comparison view |
| loanMomentumAIAnalysis | Yes | RecordPage, AppPage | AI analysis interface |
| loanMomentumAIChat | Yes | RecordPage, AppPage | Interactive AI chat |
| loanMomentumPrint | Yes | RecordPage (Product_Package__c), AppPage | Print/PDF with dev mode |
| loanMomentumAdmin | Yes | AppPage, HomePage | Admin configuration |
| loanMomentumUI | Yes | AppPage, HomePage, RecordPage | UI wrapper component |
| loanMomentumAIPrompts | No | -- | Internal prompt management |

### Visualforce Pages

| Page | Label | Description |
|---|---|---|
| LoanMomentumPrintPage | Loan Momentum Print Page | Loan comparison PDF output |
| LoanMomentumAIAnalysisPrintPage | AI Analysis Print Page | AI analysis PDF output |

### Triggers

| Trigger | Object | Description |
|---|---|---|
| ProductPackageBaselineCaptureTrigger | LLC_BI__Product_Package__c | Captures baseline loan data on record events |

### Custom Objects

| Object | Fields | Description |
|---|---|---|
| AI_Analysis_Result__c | 10 fields | AI analysis output storage |
| AI_Configuration__c | 4 fields | AI provider configuration |
| AI_Prompt_Template__c | 11 fields | Configurable prompt templates |
| Loan_Momentum_Cache__c | 9 fields | Precomputed data cache |
| Loan_Momentum_Config__c | 2 fields | Application configuration |
