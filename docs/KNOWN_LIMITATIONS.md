# Loan Momentum -- Known Limitations

**Version**: 1.0.0
**Last Updated**: 2026-02-26

---

## Platform Dependencies

### L1: nCino Platform Dependency

**Severity**: Architectural Constraint
**Impact**: Installation and runtime

Loan Momentum has a hard dependency on the nCino (`LLC_BI`) managed package, specifically:

- **Object dependency**: `LLC_BI__Product_Package__c` is the primary parent object for loan comparisons, cache records, and AI analysis results.
- **Minimum version**: LLC_BI package version 2.4045 or later (as declared in `LoanMomentumRuntimeController.cls-meta.xml`).
- **Impact**: Loan Momentum cannot be installed or used in a Salesforce org that does not have the nCino package installed. The package will fail deployment if the `LLC_BI` namespace is not present.

**Workaround**: None. nCino is a required prerequisite.

---

### L2: Lightning Experience Only

**Severity**: Platform Constraint
**Impact**: User access

Loan Momentum is built entirely with Lightning Web Components (LWC). It does not function in Salesforce Classic.

- All 7 LWC components target `lightning__AppPage`, `lightning__RecordPage`, or `lightning__HomePage`.
- Visualforce print pages are accessed via Lightning component navigation.
- No Visualforce-based UI alternatives are provided for Classic mode.

**Workaround**: Users must access Loan Momentum through Lightning Experience. Organizations still on Classic must migrate affected users to Lightning.

---

### L3: Salesforce API Version Requirement

**Severity**: Configuration Issue
**Impact**: Deployment

The project targets Salesforce API version 65.0 (`sfdx-project.json`). However, 11 components currently have mismatched API versions (ranging from 59.0 to 63.0). See `API_VERSION_REPORT.md` for the complete list.

**Impact**:
- Components on older API versions may miss security patches and platform improvements.
- AppExchange security review may flag inconsistent API versions.
- Some newer platform features may not be available to components on older versions.

**Workaround**: Update all component meta XML files to API version 65.0 before packaging.

---

## AI Provider Limitations

### L4: AI Provider Token Limits

**Severity**: Functional Limitation
**Impact**: Analysis quality and completeness

AI analysis is bounded by the AI model's context window (input + output tokens):

| Model | Context Window | Max Output Tokens |
|---|---|---|
| GPT-3.5 Turbo | ~16,385 tokens | Configurable (default: 2,000) |
| GPT-4 | ~8,192 tokens | Configurable (default: 2,000) |
| GPT-4 Turbo | ~128,000 tokens | Configurable (default: 2,000) |

**Impact**: For Product Packages with many child loans or extensive data, the loan data may exceed the model's context window. This causes:
- Truncated input data (not all loan details are analyzed)
- Analysis failures with token limit errors
- Incomplete or less accurate results

**Workaround**:
- Use GPT-4 Turbo for large loan portfolios (128K context window).
- Set `Data_Detail_Level__c` to "Summary" on prompt templates to reduce data volume.
- Split large portfolios into multiple analysis runs.

---

### L5: AI Response Non-Determinism

**Severity**: Behavioral Limitation
**Impact**: Consistency of results

AI analysis results may vary between runs even with identical input data. This is inherent to Large Language Model behavior.

- Temperature settings of 0.0 improve but do not guarantee determinism.
- Different models produce different output styles and quality.
- API-level changes by the AI provider can affect output without notice.

**Workaround**: Use low temperature values (0.1-0.3) for consistency. Compare multiple runs for critical analyses. Always treat AI output as advisory, not authoritative.

---

### L6: Single AI Provider Per Org

**Severity**: Configuration Limitation
**Impact**: Flexibility

The current architecture uses a single `AI_Configuration__c` record for AI provider settings. There is no built-in mechanism to:
- Use different AI providers for different analysis types.
- Maintain multiple active configurations simultaneously.
- Failover between providers automatically.

**Workaround**: To switch providers, edit the `AI_Configuration__c` record. For A/B testing, create separate configurations and swap them manually.

---

## Data and Performance Limitations

### L7: Cache Payload Size Limit (131,072 Characters)

**Severity**: Data Constraint
**Impact**: Large loan portfolios

The `Loan_Momentum_Cache__c.Cache_Payload__c` field uses a Salesforce `LongTextArea` with a maximum length of 131,072 characters. This is the maximum allowed by the Salesforce platform.

**Impact**: For Product Packages with very large datasets (many child loans, extensive field mappings), the serialized JSON payload may exceed this limit, causing:
- Cache build failures (status: "Failed")
- Missing data in comparison views
- Print page rendering issues

**Workaround**:
- Reduce the number of fields in the comparison configuration.
- Split caching across multiple records (requires code modification).
- Increase data compression in the serialization layer.

---

### L8: Precompute Batch Job Size (5 Loans Per Execution)

**Severity**: Performance Constraint
**Impact**: Large portfolios

The `LoanMomentumPrecomputeJob` batch class processes up to 5 loans per batch execution. This limit exists to:
- Stay within Salesforce governor limits for heap size and callout limits.
- Prevent long-running batch operations from timing out.
- Manage memory consumption during JSON serialization.

**Impact**: For organizations with thousands of active Product Packages, full precomputation may take multiple batch cycles to complete.

**Workaround**:
- Schedule the precompute job to run during off-peak hours (e.g., nightly at 2 AM).
- Increase batch size cautiously (monitor for governor limit exceptions).
- Implement priority-based precomputation (process recently modified packages first).

---

### L9: Configuration JSON Field Split

**Severity**: Data Constraint
**Impact**: Configuration management

Application configuration is stored as JSON in `Loan_Momentum_Config__c`. Because a single Long Text Area field may not be sufficient, the config is split across two fields:
- `ConfigJson__c` (primary)
- `ConfigJson2__c` (overflow)

**Impact**: Manual editing of configuration requires understanding the split boundary. JSON validation must span both fields.

**Workaround**: Use the Admin LWC component (`loanMomentumAdmin`) which handles split/merge automatically. Avoid editing the raw fields directly.

---

## UI and Reporting Limitations

### L10: No Direct Email PDF Integration

**Severity**: Feature Gap
**Impact**: User workflow

PDF reports generated from the Visualforce print pages must be saved locally and then manually attached to emails or Salesforce records. There is no built-in "Email as PDF" functionality.

**Workaround**: Save the print page as PDF using the browser's print dialog ("Save as PDF" printer), then attach to email or upload to Salesforce Files.

---

### L11: Print Page Formatting

**Severity**: UI Limitation
**Impact**: Report presentation

The Visualforce print pages (`LoanMomentumPrintPage`, `LoanMomentumAIAnalysisPrintPage`) have the following limitations:

- **Browser dependency**: PDF rendering quality varies between browsers. Chrome produces the most consistent results.
- **No dynamic page sizing**: Pages are formatted for standard A4/Letter. Large datasets may result in multiple pages without automatic table continuation headers.
- **No watermarking**: Draft/Confidential watermarks are not built in.
- **Background graphics**: Browser "Background graphics" option must be enabled in print settings for colors and highlighting to appear.

**Workaround**: Use Google Chrome for PDF generation. Enable "Background graphics" in print settings.

---

### L12: LWC Component Not Available in Flows

**Severity**: Feature Gap
**Impact**: Automation

Loan Momentum LWC components cannot be embedded in Salesforce Screen Flows. The components target Lightning pages (`lightning__RecordPage`, `lightning__AppPage`, `lightning__HomePage`) but do not include `lightning__FlowScreen` as a target.

**Workaround**: The `LoanMomentumBaselineCaptureAction` is an invocable Apex action that can be called from Flows. Other operations require navigation to the Lightning page.

---

## Security and Compliance Limitations

### L13: Visualforce CSRF Token Not Enforced

**Severity**: Security Consideration
**Impact**: Security review

Both Visualforce pages have `confirmationTokenRequired` set to `false`. While these pages are read-only print views and do not perform state-changing operations, enabling CSRF protection would strengthen the security posture.

**Workaround**: Evaluate enabling `confirmationTokenRequired` if the pages are modified to include form submissions in future releases.

---

### L14: No Built-In Data Retention Automation

**Severity**: Compliance Gap
**Impact**: Data management

There is no automated mechanism for purging old AI Analysis Result records or expired cache records. Data accumulates indefinitely unless manually managed.

**Impact for compliance**: Banking regulations may require specific data retention and destruction schedules.

**Workaround**: Create a scheduled Apex job or Flow to purge records older than the retention period. Alternatively, use Salesforce Big Objects for long-term archival.

---

### L15: Namespace Not Yet Registered

**Severity**: Packaging Blocker
**Impact**: AppExchange submission

The `sfdx-project.json` has an empty `namespace` field. A namespace must be registered in a Developer Edition org before creating a managed package for AppExchange.

**Impact**: The package cannot be submitted to AppExchange without a namespace.

**Workaround**: Follow the instructions in `NAMESPACE_INSTRUCTIONS.md` to register a namespace.

---

## Summary Table

| ID | Limitation | Severity | Category |
|---|---|---|---|
| L1 | nCino platform dependency | Architectural | Platform |
| L2 | Lightning Experience only | Platform | Platform |
| L3 | API version inconsistencies (11 components) | Configuration | Platform |
| L4 | AI provider token limits | Functional | AI |
| L5 | AI response non-determinism | Behavioral | AI |
| L6 | Single AI provider per org | Configuration | AI |
| L7 | Cache payload 131,072 char limit | Data | Performance |
| L8 | Batch job limited to 5 loans/execution | Performance | Performance |
| L9 | Config JSON split across two fields | Data | Data |
| L10 | No direct email PDF integration | Feature Gap | Reporting |
| L11 | Print page browser-dependent formatting | UI | Reporting |
| L12 | LWC not available in Flows | Feature Gap | Integration |
| L13 | VF CSRF token not enforced | Security | Security |
| L14 | No automated data retention/purge | Compliance | Security |
| L15 | Namespace not registered | Packaging | Packaging |
