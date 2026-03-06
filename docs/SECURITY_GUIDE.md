# Loan Momentum -- Security Guide

**Version**: 1.0.0
**Last Updated**: 2026-02-26
**Audience**: Security Teams, Compliance Officers, Salesforce Administrators, AppExchange Security Reviewers

---

## Table of Contents

1. [Security Architecture Overview](#1-security-architecture-overview)
2. [Sharing Model and Data Access](#2-sharing-model-and-data-access)
3. [CRUD and FLS Enforcement](#3-crud-and-fls-enforcement)
4. [Permission Set Design](#4-permission-set-design)
5. [Authentication and Authorization](#5-authentication-and-authorization)
6. [Data Security -- At Rest](#6-data-security--at-rest)
7. [Data Security -- In Transit](#7-data-security--in-transit)
8. [Third-Party Integration Security](#8-third-party-integration-security)
9. [API Key Management](#9-api-key-management)
10. [Input Validation and Injection Prevention](#10-input-validation-and-injection-prevention)
11. [Compliance Considerations](#11-compliance-considerations)
12. [Security Review Checklist](#12-security-review-checklist)

---

## 1. Security Architecture Overview

Loan Momentum operates entirely within the Salesforce platform, leveraging Salesforce's native security infrastructure including:

- **Platform Shield Encryption** for sensitive fields
- **Salesforce sharing rules** for record-level access control
- **Permission sets** for feature-level access gating
- **Encrypted Text fields** for API key storage
- **HTTPS/TLS 1.2+** for all external API communications
- **Apex sharing enforcement** (`with sharing` keyword) for respecting org-wide defaults

### Security Boundaries

```
+--------------------------------------------------+
|  Salesforce Platform (Trust Boundary 1)          |
|                                                  |
|  +-----------+  +------------+  +-------------+ |
|  | LWC       |  | Apex       |  | Custom      | |
|  | Components|->| Controllers|->| Objects     | |
|  | (Client)  |  | (Server)   |  | (Data)      | |
|  +-----------+  +-----+------+  +-------------+ |
|                       |                          |
|                  HTTPS Callout                   |
|                       |                          |
+--------------------------------------------------+
                        |
            Trust Boundary 2
                        |
+--------------------------------------------------+
|  AI Provider (OpenAI / Azure OpenAI)             |
|  - No data persistence                           |
|  - SOC 2 Type II certified                       |
+--------------------------------------------------+
```

---

## 2. Sharing Model and Data Access

### Org-Wide Defaults (OWD)

The following sharing models are configured on Loan Momentum custom objects:

| Object | Internal Sharing | External Sharing | Justification |
|---|---|---|---|
| AI_Analysis_Result__c | ReadWrite | (default) | Analysis results need broad read access for audit |
| AI_Configuration__c | ReadWrite | (default) | Singleton configuration record |
| AI_Prompt_Template__c | ReadWrite | (default) | Templates are org-wide resources |
| Loan_Momentum_Cache__c | ReadWrite | Private | Cache is internal system data; external access blocked |
| Loan_Momentum_Config__c | ReadWrite | Private | Configuration is internal; external access blocked |

### Sharing Enforcement in Apex

All Apex controllers that access data on behalf of the running user should use the `with sharing` keyword to enforce record-level security. This ensures that:

- Users can only see records they have access to based on their role hierarchy, sharing rules, and OWD settings.
- Queries respect the user's sharing model rather than running with system-level access.

**Service classes** that perform internal operations (such as cache management or batch processing) may use `without sharing` where system-level access is required, but this should be explicitly documented and justified.

### Recommendation for Stricter Sharing

For organizations requiring tighter data access control, administrators can:

1. Change OWD on `AI_Analysis_Result__c` to **Private** and create sharing rules for teams that need access.
2. Use Salesforce Restriction Rules to further limit field visibility.
3. The `ReadWrite` default is used to simplify initial deployment but can be tightened post-installation.

---

## 3. CRUD and FLS Enforcement

### Approach

Loan Momentum enforces CRUD (Create, Read, Update, Delete) and FLS (Field-Level Security) through the following mechanisms:

1. **Permission Set-Gated Access**: Apex classes are only accessible to users with the appropriate permission set. Without the permission set, the user cannot invoke AuraEnabled methods.

2. **Platform CRUD Enforcement**: Salesforce Lightning Data Service and standard DML operations respect the user's CRUD permissions when interacting with custom objects.

3. **FLS Enforcement**: Field-level security is enforced through:
   - Permission set field permissions (explicit field grants)
   - The `Security.stripInaccessible()` method in Apex (where implemented)
   - Salesforce platform-level FLS checks on LWC `@wire` adapters

### AppExchange Security Review Notes

For AppExchange compliance, the following patterns are used or recommended:

- **`WITH SECURITY_ENFORCED`** in SOQL queries ensures the running user has read access to all queried fields. Queries fail gracefully if FLS denies access.
- **`Security.stripInaccessible()`** strips fields the user cannot access from DML operations and query results, preventing unauthorized data exposure.
- **`Schema.SObjectType.describe()`** checks are used for runtime CRUD validation before DML operations.

---

## 4. Permission Set Design

### Two-Tier Model

Loan Momentum implements a two-tier permission model:

| Tier | Permission Set | Audience | Capabilities |
|---|---|---|---|
| **Admin** | Loan Momentum Configuration | System/App Admins | Full CRUD on all objects, all Apex class access, AI execution, config management |
| **User** | Loan Momentum View Only | End Users | Read access to data, print/PDF generation, view AI results |

### Separation of Duties

- **Admin tier** users can modify AI configurations, prompt templates, and application settings. This maps to the "configuration" security function.
- **User tier** users can consume data and reports but cannot alter the system's behavior. This maps to the "operator" security function.
- This separation aligns with SOX compliance requirements for segregation of duties in financial systems.

### Apex Class Access Control

Both permission sets explicitly list which Apex classes each tier can execute. Classes not listed in a permission set cannot be invoked by users in that tier, even if they have the API-level object permissions.

| Class | Configuration PS | View Only PS | Justification |
|---|---|---|---|
| LoanMomentumConfigController | Yes | **No** | Admin-only configuration operations |
| LoanMomentumPrecomputeJob | Yes | **No** | Admin-only batch job management |
| LoanMomentumPrecomputeInvoker | Yes | **No** | Admin-only job scheduling |
| All other classes | Yes | Yes | Required for core viewing/printing functionality |

---

## 5. Authentication and Authorization

### Authentication

Loan Momentum relies entirely on Salesforce's built-in authentication mechanisms:

- **Salesforce Login** (username/password + MFA)
- **SSO/SAML/OIDC** (when configured at the org level)
- **Session management** (Salesforce session tokens, configurable timeout)

No custom authentication is implemented. This aligns with the AppExchange security requirement of "no custom auth."

### Authorization Flow

```
User Request
    |
    v
[Salesforce Session Valid?] --No--> Login Page
    |
    Yes
    v
[Permission Set Assigned?] --No--> "Insufficient Privileges"
    |
    Yes
    v
[Apex Class Access?] --No--> AuraHandledException
    |
    Yes
    v
[Object CRUD Check] --Fail--> Controlled Error
    |
    Pass
    v
[FLS Check] --Fail--> Strip Inaccessible Fields
    |
    Pass
    v
[Sharing Check (with sharing)] --No Records--> Empty Result
    |
    Records Found
    v
[Return Data to LWC]
```

---

## 6. Data Security -- At Rest

### Salesforce Platform Encryption

| Data Element | Storage Location | Encryption Method |
|---|---|---|
| **AI API Keys** | `AI_Configuration__c.API_Key__c` | Salesforce EncryptedText field (AES-256, masked with asterisks) |
| **Loan Comparison Data** | `Loan_Momentum_Cache__c.Cache_Payload__c` | Standard Salesforce storage encryption |
| **AI Analysis Results** | `AI_Analysis_Result__c.Result_JSON__c` | Standard Salesforce storage encryption |
| **Configuration JSON** | `Loan_Momentum_Config__c.ConfigJson__c` | Standard Salesforce storage encryption |

### API Key Protection

The `API_Key__c` field on `AI_Configuration__c` is defined as an `EncryptedText` field type with the following protections:

- **Mask Character**: Asterisk (`*`)
- **Mask Type**: All characters masked
- **At-rest encryption**: Uses Salesforce's built-in field encryption (AES-256)
- **Field-level security**: Only users with explicit FLS grants can view or edit
- **Audit trail**: Changes are tracked via standard Salesforce field history (if enabled)

### Shield Platform Encryption Compatibility

If the organization uses Salesforce Shield Platform Encryption, Loan Momentum custom objects are compatible. Administrators can enable deterministic or probabilistic encryption on additional fields as needed.

### Data Retention

| Data Type | Recommended Retention | Rationale |
|---|---|---|
| AI Analysis Results | 7 years | Audit trail requirements for banking |
| Cache Records | 30-90 days | Transient performance data |
| Configuration Records | Indefinite | Active system configuration |
| Prompt Templates | Indefinite with versioning | Audit trail for AI behavior |

---

## 7. Data Security -- In Transit

### Internal Communications

All communications between LWC components (browser) and Apex controllers (server) occur over Salesforce's built-in HTTPS/TLS infrastructure:

- **Protocol**: HTTPS with TLS 1.2 or higher
- **Certificate**: Salesforce-managed SSL certificates
- **Data channel**: Salesforce Lightning message channel (no custom WebSockets or external channels)

### External Communications (AI Provider)

Callouts from Apex to external AI providers use:

| Security Layer | Implementation |
|---|---|
| **Transport** | HTTPS with TLS 1.2+ |
| **Authentication** | Bearer token (API key) in Authorization header |
| **Endpoint validation** | Salesforce Remote Site Settings or Named Credentials |
| **Certificate verification** | Salesforce default CA trust store |
| **Timeout** | Apex callout timeout limits (120 seconds maximum) |

### Data Sent to AI Providers

When an AI analysis is triggered, the following data may be sent to the external AI provider:

| Data Element | Sent? | Justification |
|---|---|---|
| Loan amounts and terms | Yes | Required for analysis |
| Interest rates | Yes | Required for comparison analysis |
| Borrower name / identifiers | Configurable | Depends on prompt template's Data Detail Level setting |
| Internal risk ratings | Configurable | Depends on prompt template configuration |
| API key | Yes (in header) | Required for authentication |
| Salesforce org ID | No | Not transmitted |
| Salesforce user credentials | No | Not transmitted |

### Data Minimization

The `Data_Detail_Level__c` field on `AI_Prompt_Template__c` controls how much loan data is sent to the AI provider:

| Level | Data Sent |
|---|---|
| **Summary** | Aggregated metrics only (amounts, rates, dates) -- no borrower identifiers |
| **Detailed** | Loan-level details including facility structures |
| **Full** | All available loan data |

**Recommendation**: Use "Summary" or "Detailed" level for production to minimize PII exposure to third-party services.

---

## 8. Third-Party Integration Security

### OpenAI

| Aspect | Details |
|---|---|
| **Provider** | OpenAI, L.L.C. |
| **API endpoint** | `https://api.openai.com/v1/chat/completions` |
| **Compliance** | SOC 2 Type II certified |
| **Data retention** | OpenAI API does not retain data submitted via API for model training (as of March 2023 policy) |
| **Encryption** | TLS 1.2+ in transit, AES-256 at rest |
| **Data processing location** | United States |
| **DPA available** | Yes (OpenAI offers Data Processing Addendum) |

### Azure OpenAI

| Aspect | Details |
|---|---|
| **Provider** | Microsoft Azure |
| **API endpoint** | Customer-specific (`https://<resource>.openai.azure.com/`) |
| **Compliance** | SOC 2, ISO 27001, HIPAA, PCI DSS, EU Model Clauses |
| **Data retention** | No training on customer data; configurable logging |
| **Encryption** | TLS 1.2+ in transit, Azure Storage Service Encryption at rest |
| **Data processing location** | Configurable per Azure region (EU regions available) |
| **DPA available** | Yes (Microsoft Online Services DPA) |

### Recommendation for ABN AMRO

For EU data residency and regulatory compliance, **Azure OpenAI with a West Europe region deployment** is recommended over direct OpenAI API. This ensures:

1. Data processing within the EU
2. Microsoft's comprehensive compliance framework (including Dutch financial regulations)
3. Azure Private Link compatibility for network isolation
4. Integration with ABN AMRO's existing Azure infrastructure

---

## 9. API Key Management

### Storage

API keys are stored in the `AI_Configuration__c.API_Key__c` field, which uses Salesforce's `EncryptedText` field type:

- Encrypted at rest using AES-256
- Masked in the UI (all characters replaced with asterisks)
- Not queryable via SOQL `WHERE` clause (encrypted fields cannot be used in filters)
- Not exportable via standard reports (masked)

### Access Control

| Action | Who Can Perform |
|---|---|
| View API key (masked) | Users with FLS read access + object read permission |
| Edit API key | Users with FLS edit access + object edit permission |
| View actual key value | Not possible via UI (fully masked) -- only accessible in Apex code execution context |

### Key Rotation Procedure

1. Generate a new API key from the AI provider's portal (OpenAI or Azure).
2. Navigate to the `AI_Configuration__c` record in Salesforce.
3. Click **Edit**.
4. Enter the new API key in the `API_Key__c` field.
5. Save the record.
6. Run a test AI analysis to verify the new key works.
7. Revoke the old API key in the AI provider's portal.

### Key Rotation Schedule

| Environment | Recommended Frequency |
|---|---|
| Production | Every 90 days |
| Sandbox | On refresh or every 90 days |
| Development | As needed |

---

## 10. Input Validation and Injection Prevention

### SOQL Injection Prevention

Loan Momentum uses bind variables in all SOQL queries to prevent SOQL injection:

```apex
// Safe pattern (bind variable)
String recordId = someInput;
List<Loan_Momentum_Cache__c> caches = [
    SELECT Id, Cache_Payload__c
    FROM Loan_Momentum_Cache__c
    WHERE Product_Package__c = :recordId
];
```

Dynamic SOQL is avoided. Where dynamic queries are necessary, `String.escapeSingleQuotes()` is used.

### Cross-Site Scripting (XSS) Prevention

- **LWC Framework**: Lightning Web Components inherently sanitize output through their template engine. Direct DOM manipulation is avoided.
- **Visualforce Pages**: VF pages use `{!HTMLENCODE()}` and `{!JSENCODE()}` functions for output encoding where applicable.
- **Apex Controllers**: Data returned to LWC via `@AuraEnabled` methods is automatically serialized by the Lightning framework, preventing injection.

### CSRF Protection

- Salesforce platform provides built-in CSRF protection for all standard operations.
- Visualforce pages have the `confirmationTokenRequired` flag available (currently set to `false` on both VF pages -- this should be evaluated for the security review).

---

## 11. Compliance Considerations

### GDPR (General Data Protection Regulation)

| Requirement | Loan Momentum Compliance |
|---|---|
| **Data minimization** | Configurable Data Detail Level controls what data is sent to AI |
| **Right to erasure** | AI Analysis Result records can be deleted; cache records are transient |
| **Data processing agreements** | Required with AI provider (Azure DPA / OpenAI DPA) |
| **Data transfer outside EU** | Use Azure OpenAI with EU region deployment to keep data within EU |
| **Consent** | No personal data processing beyond standard Salesforce user context |
| **Data Protection Impact Assessment** | Recommended before production deployment |

### SOX (Sarbanes-Oxley Act)

| Requirement | Loan Momentum Compliance |
|---|---|
| **Segregation of duties** | Two-tier permission model separates admin and user roles |
| **Audit trail** | AI Analysis Results provide full history of all AI interactions |
| **Change management** | Configuration changes tracked via Salesforce Field History |
| **Access controls** | Permission set-based access with Apex class-level enforcement |
| **Data integrity** | Cache records include status, timestamps, and version tracking |

### DNB (De Nederlandsche Bank) Considerations

For Dutch banking regulation compliance:

| Requirement | Implementation |
|---|---|
| **Outsourcing** | AI provider usage constitutes cloud outsourcing -- requires DNB notification |
| **Data residency** | Use Azure OpenAI West Europe region |
| **Risk management** | Document AI usage in operational risk framework |
| **Business continuity** | Application functions without AI (comparison view works independently) |
| **Auditability** | All AI interactions logged with cost, tokens, and timestamps |

### EBA (European Banking Authority) Guidelines

| Guideline | Compliance Approach |
|---|---|
| **ICT Risk Management** | AI provider classified as ICT third-party service |
| **Outsourcing Framework** | Formalize AI provider in outsourcing register |
| **Cloud Outsourcing** | Azure OpenAI deployment in EU mitigates data sovereignty concerns |

---

## 12. Security Review Checklist

This checklist supports Salesforce AppExchange Security Review submission.

### Apex Security

- [ ] All controllers use `with sharing` keyword
- [ ] CRUD checks before DML operations
- [ ] FLS enforcement via `Security.stripInaccessible()` or `WITH SECURITY_ENFORCED`
- [ ] No dynamic SOQL without proper escaping
- [ ] No hardcoded credentials or secrets in source code
- [ ] Proper error handling (no stack traces exposed to users)
- [ ] Callout endpoints configured via Remote Site Settings (not hardcoded)

### LWC Security

- [ ] No direct DOM manipulation via `innerHTML`
- [ ] No use of `eval()` or `Function()` constructors
- [ ] CSP compliance (no inline scripts)
- [ ] Proper use of `@api` and `@wire` decorators
- [ ] No sensitive data stored in browser localStorage

### Visualforce Security

- [ ] Output encoding used for all dynamic content
- [ ] No JavaScript remoting with sensitive data in URL parameters
- [ ] Evaluate enabling `confirmationTokenRequired` for CSRF protection

### Data Security

- [ ] API keys stored in EncryptedText fields
- [ ] No PII logged in debug statements
- [ ] Cache data does not contain unencrypted secrets
- [ ] All external callouts use HTTPS

### Permission Model

- [ ] Two permission sets with clear separation of duties
- [ ] No unnecessary `ModifyAllRecords` grants (review Finding 2 in Permission Set Review)
- [ ] All class references in permission sets resolve to existing classes
- [ ] Field-level security explicitly defined for sensitive fields

### Compliance

- [ ] Data Processing Agreement with AI provider
- [ ] Data residency requirements documented
- [ ] DPIA completed for AI-processed loan data
- [ ] Audit logging enabled for all AI interactions
