# Loan Momentum -- User Guide

**Version**: 1.0.0
**Last Updated**: 2026-02-26
**Audience**: Relationship Managers, Credit Analysts, Portfolio Managers

---

## Table of Contents

1. [What Is Loan Momentum?](#1-what-is-loan-momentum)
2. [Getting Started](#2-getting-started)
3. [Using the Comparison View](#3-using-the-comparison-view)
4. [Running AI Analysis](#4-running-ai-analysis)
5. [Interactive AI Chat](#5-interactive-ai-chat)
6. [Printing and Exporting Reports](#6-printing-and-exporting-reports)
7. [Understanding the Metrics](#7-understanding-the-metrics)
8. [Frequently Asked Questions](#8-frequently-asked-questions)

---

## 1. What Is Loan Momentum?

Loan Momentum is a Salesforce application that works alongside nCino to help you analyze and compare loan portfolios. When a borrower's loan facility is being restructured, modified, or renewed, Loan Momentum shows you exactly what is changing -- and what those changes mean.

### What You Can Do

- **Compare Loans**: See a side-by-side comparison of the original (baseline) loan terms against the proposed new terms.
- **AI-Powered Analysis**: Run intelligent analysis on loan data using advanced AI models that assess risk, compliance, financial impact, and operational considerations.
- **Chat with AI**: Ask follow-up questions about your loan data in a conversational interface.
- **Generate Reports**: Print professional PDF reports of comparisons and AI analyses for client meetings, credit committees, or audit documentation.

### How It Works

1. When a loan facility (Product Package) is created or modified in nCino, Loan Momentum automatically captures a snapshot of the original terms (the "baseline").
2. As changes are made to the facility, Loan Momentum tracks the differences between the baseline and the current proposed terms.
3. You can then view these differences, run AI analysis on them, and generate reports.

---

## 2. Getting Started

### Accessing Loan Momentum

Loan Momentum components appear directly on nCino Product Package record pages. To access them:

1. Navigate to a **Product Package** record in Salesforce Lightning Experience.
2. Scroll to the section of the page where Loan Momentum components are placed (your administrator will have configured the page layout).
3. You will see one or more of the following panels:
   - **Loan Momentum View** -- The main comparison interface
   - **AI Analysis** -- AI-powered analysis panel
   - **AI Chat** -- Conversational AI interface

> **Note**: If you do not see Loan Momentum components on the record page, contact your Salesforce administrator to verify your permission set assignment and page layout configuration.

### Permission Requirements

You need one of the following permission sets assigned to your user:

| Permission Set | What You Can Do |
|---|---|
| **Loan Momentum View Only** | View comparisons, print reports, view AI analysis results |
| **Loan Momentum Configuration** | Everything above, plus manage configuration and prompt templates |

Contact your Salesforce administrator if you need access.

---

## 3. Using the Comparison View

The Comparison View is the primary interface for understanding what has changed in a loan facility.

### Reading the Comparison

The comparison view displays loan data in a structured layout:

- **Left Column / Baseline**: The original loan terms as they were when the baseline was captured.
- **Right Column / Proposed**: The current proposed terms as they exist in the nCino Product Package.
- **Highlighted Differences**: Fields that have changed between baseline and proposed are visually highlighted so you can quickly identify modifications.

### What Gets Compared

Loan Momentum compares key loan attributes including (but not limited to):

- Loan amounts and commitment levels
- Interest rates and pricing structures
- Maturity dates and term lengths
- Collateral and covenant details
- Fee structures
- Risk ratings and classifications

### Child Loan Facilities

If a Product Package contains multiple child loan facilities, Loan Momentum displays comparison data for each individual facility. Scroll through the comparison view to see all child loans.

### Baseline Data

The baseline represents a point-in-time snapshot of the loan facility. Baselines are automatically captured when specific events occur (such as a status change on the Product Package). You do not need to manually create baselines.

> **Tip**: If the comparison view shows "No baseline data available," it means a baseline has not yet been captured for this Product Package. This typically happens for brand-new facilities that have not yet been through a status transition.

---

## 4. Running AI Analysis

Loan Momentum integrates with AI services to provide intelligent analysis of your loan data.

### Available Analysis Types

| Analysis Type | What It Does |
|---|---|
| **Metrics Dashboard** | Generates key performance metrics and summary statistics |
| **Risk Analysis** | Identifies potential risks in the loan structure and terms |
| **Comparison Summary** | Creates a narrative summary of changes between baseline and proposed |
| **Executive Report** | Generates a high-level summary suitable for credit committee review |
| **Compliance Check** | Reviews loan terms against regulatory and policy requirements |
| **Anomaly Detection** | Identifies unusual patterns or outliers in the loan data |

### Running an Analysis

1. On the Product Package record page, locate the **AI Analysis** component.
2. Select the analysis type you want to run from the available templates.
3. Click the **Run Analysis** button (or equivalent action).
4. Wait for the analysis to complete. A spinner or progress indicator will be displayed.
5. When complete, the results will be shown directly in the component.

### Understanding Analysis Results

AI analysis results include:

- **Analysis Output**: The AI-generated analysis text, which may include structured sections such as summary, key findings, risks, and recommendations.
- **Status**: Indicates whether the analysis completed successfully.
  - *Completed*: Analysis ran successfully.
  - *Pending*: Analysis is currently running.
  - *Failed*: Analysis encountered an error (contact your administrator).
- **Tokens Used**: The number of AI tokens consumed (relevant for cost tracking).
- **Cost**: The estimated API cost for the analysis call.
- **Analysis Date**: When the analysis was performed.

### Analysis Best Practices

- Run analysis after all proposed changes have been entered, not during active editing.
- For the most meaningful results, ensure both baseline and proposed data are complete.
- Use the **Comparison Summary** type for a quick overview before diving into specific analyses.
- Run **Compliance Check** before submitting to credit committee for regulatory assurance.

---

## 5. Interactive AI Chat

The AI Chat component provides a conversational interface for asking follow-up questions about your loan data.

### How to Use AI Chat

1. Locate the **AI Chat** component on the Product Package record page.
2. Type your question in the input field. Examples:
   - "What are the key risks in this modification?"
   - "How does the proposed rate compare to market benchmarks?"
   - "Summarize the collateral changes."
   - "What impact does the maturity extension have on the bank's exposure?"
3. Press Enter or click Send.
4. The AI will respond based on the loan data associated with the current Product Package.

### Tips for Effective Questions

- **Be specific**: "What is the impact of the 50bps rate increase?" is better than "Tell me about the rate."
- **Reference the data**: The AI has access to both baseline and proposed loan data, so you can ask comparative questions.
- **Follow up**: You can ask follow-up questions within the same conversation to drill deeper into a topic.
- **Context matters**: The AI understands the nCino loan structure, so you can use banking terminology freely.

### Chat History

Chat interactions are stored as AI Analysis Result records with the `Is_Chat__c` flag set to true. This provides an audit trail of all AI interactions related to a Product Package.

---

## 6. Printing and Exporting Reports

Loan Momentum provides two print-ready report formats.

### Loan Comparison Report

This report provides a formatted, printable version of the loan comparison data.

**To generate**:
1. On the Product Package record page, locate the **Print** component or button.
2. Click **Print Comparison** (or equivalent action).
3. A new browser tab opens with the Visualforce print page (`LoanMomentumPrintPage`).
4. Use your browser's print function (Ctrl+P / Cmd+P) or the on-page print button.
5. To save as PDF, select "Save as PDF" as the printer destination in the print dialog.

### AI Analysis Report

This report provides a formatted, printable version of AI analysis results.

**To generate**:
1. After running an AI analysis (see Section 4), look for the print option within the AI Analysis component.
2. Click **Print AI Analysis** (or equivalent action).
3. A new browser tab opens with the AI Analysis print page (`LoanMomentumAIAnalysisPrintPage`).
4. Use your browser's print function to print or save as PDF.

### Report Contents

**Loan Comparison Report includes**:
- Product Package header information
- Baseline vs. Proposed terms comparison table
- Child loan facility details
- Change highlighting

**AI Analysis Report includes**:
- Analysis metadata (date, model used, template type)
- Full AI analysis output
- Token and cost information
- Product Package context

### Tips for Professional Reports

- Use **Chrome** for the best PDF rendering quality.
- When saving as PDF, select "Background graphics" in print options to preserve highlighting and colors.
- Reports are formatted for A4/Letter paper size in landscape orientation.
- For credit committee packages, generate both the Comparison Report and an Executive Report AI Analysis.

---

## 7. Understanding the Metrics

### Loan Comparison Metrics

When reviewing loan comparisons, pay attention to these key areas:

| Metric Category | What to Look For |
|---|---|
| **Amount Changes** | Increases or decreases in loan commitment, drawn amounts, or available balances |
| **Rate Changes** | Movement in interest rates, spread, or benchmark indices |
| **Term Changes** | Extensions or reductions in maturity dates, amortization schedules |
| **Risk Rating** | Changes in internal risk ratings or classifications |
| **Collateral** | Additions, removals, or revaluations of collateral |
| **Covenants** | New covenants added, existing covenants modified or waived |
| **Fees** | Changes to origination fees, commitment fees, or other charges |

### Interpreting AI Analysis

AI analysis outputs use the following conventions:

- **Risk indicators**: Items flagged as high risk are clearly labeled. Review these first.
- **Numerical comparisons**: The AI will reference specific numbers from the loan data. Cross-reference these with the comparison view for accuracy.
- **Recommendations**: AI recommendations are advisory. They do not replace institutional credit policy or regulatory requirements.
- **Confidence levels**: Some analyses include confidence indicators. Higher confidence means the AI had more data to work with.

### Cost Tracking

Each AI analysis incurs a small cost based on the AI model and token usage:

| Model | Approximate Cost Per Analysis |
|---|---|
| GPT-3.5 Turbo | $0.002 - $0.01 |
| GPT-4 | $0.03 - $0.10 |
| GPT-4 Turbo | $0.01 - $0.05 |

Your administrator can view aggregate cost reports. The `Expected Cost Per Call` field on prompt templates provides per-template cost estimates.

---

## 8. Frequently Asked Questions

### General

**Q: Does Loan Momentum work in Salesforce Classic?**
A: No. Loan Momentum requires Lightning Experience. The LWC components are not compatible with Classic.

**Q: Can I use Loan Momentum without nCino?**
A: No. Loan Momentum is built specifically for the nCino platform and depends on the `LLC_BI__Product_Package__c` object and related nCino data model.

**Q: Is my loan data sent to external AI services?**
A: When you run an AI analysis or use the AI Chat, relevant loan data from the current Product Package is sent to the configured AI provider (OpenAI or Azure OpenAI) for processing. The data is transmitted over encrypted HTTPS connections. No data is stored by the AI provider beyond the duration of the API call. Consult your administrator or the Security Guide for detailed information.

### Comparison View

**Q: Why do I see "No baseline data" for a Product Package?**
A: A baseline has not yet been captured. Baselines are triggered automatically during specific lifecycle events (e.g., status changes). If the facility is newly created and has not yet transitioned through a baseline capture event, no baseline will exist.

**Q: Can I manually trigger a baseline capture?**
A: This depends on your administrator's configuration. The `LoanMomentumBaselineCaptureAction` is an invocable action that can be wired to buttons or flows. Ask your administrator.

**Q: Why do some fields show no changes even though I know the data changed?**
A: The comparison view only shows fields that are configured in the Loan Momentum configuration. If a field is not in the configuration, its changes will not be displayed. Contact your administrator to add additional fields.

### AI Analysis

**Q: How long does an AI analysis take?**
A: Typically 10-30 seconds, depending on the complexity of the loan data and the AI model used. GPT-4 analyses take longer than GPT-3.5 Turbo but provide more detailed output.

**Q: Can I re-run an analysis?**
A: Yes. Each analysis run creates a new AI Analysis Result record. Previous results are preserved for audit and comparison purposes.

**Q: The AI analysis returned an error. What should I do?**
A: Check the error message on the AI Analysis Result record. Common causes include API key expiration, network connectivity issues, or token limits. Contact your administrator if the issue persists.

**Q: Are AI responses always accurate?**
A: AI analysis provides advisory insights based on the loan data provided. Responses should be reviewed by qualified professionals and are not a substitute for formal credit analysis, risk assessment, or regulatory compliance review.

### Printing

**Q: The print page looks different from the screen view. Is this normal?**
A: Yes. The print pages are specifically formatted for paper output and may have a different layout than the on-screen components.

**Q: Can I email the PDF directly from Salesforce?**
A: Currently, you must save the PDF locally first, then attach it to an email. Direct email integration may be available in a future release.

**Q: The PDF is missing data or shows blank sections.**
A: Ensure the cache is populated for the Product Package. If the cache is stale or missing, the print page may not have data to display. Try refreshing the comparison view first, then attempting the print again.
