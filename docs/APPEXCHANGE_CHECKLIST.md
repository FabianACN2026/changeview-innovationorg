# Loan Momentum -- AppExchange Submission Checklist

**Version**: 1.0.0
**Last Updated**: 2026-02-26
**Target**: Salesforce AppExchange Managed Package

---

## Status Legend

- **DONE** -- Completed and verified
- **TODO** -- Not yet started or incomplete
- **IN PROGRESS** -- Work has begun but is not complete
- **BLOCKED** -- Waiting on external dependency or decision
- **N/A** -- Not applicable

---

## 1. Salesforce Organization Setup

| # | Item | Status | Notes |
|---|---|---|---|
| 1.1 | Developer Edition org created for packaging | TODO | Dedicated DE org required for managed package |
| 1.2 | Namespace prefix registered | TODO | See `NAMESPACE_INSTRUCTIONS.md` |
| 1.3 | Dev Hub enabled and linked | TODO | Required for 2GP packaging |
| 1.4 | Namespace linked to Dev Hub | TODO | Must be done after 1.2 and 1.3 |
| 1.5 | ISVforce Partner Program enrollment | TODO | Required for AppExchange listing |
| 1.6 | Environment Hub configured | TODO | For managing test orgs |

---

## 2. Package Configuration

| # | Item | Status | Notes |
|---|---|---|---|
| 2.1 | `sfdx-project.json` updated with package config | DONE | Package name, version, description configured |
| 2.2 | `sourceApiVersion` set to 65.0 | DONE | Verified in `sfdx-project.json` |
| 2.3 | All component API versions consistent (65.0) | TODO | 11 components have mismatched versions -- see `API_VERSION_REPORT.md` |
| 2.4 | Namespace configured in `sfdx-project.json` | TODO | Blocked on namespace registration (1.2) |
| 2.5 | Package aliases populated with actual IDs | TODO | Blocked on package creation |
| 2.6 | Package dependencies declared (nCino/LLC_BI) | TODO | Must declare `LLC_BI` as package dependency |
| 2.7 | `project-scratch-def.json` created/updated | TODO | Required for scratch org creation and package testing |

---

## 3. Code Quality and Security

| # | Item | Status | Notes |
|---|---|---|---|
| 3.1 | All Apex classes use `with sharing` keyword | TODO | Must audit all 15 classes |
| 3.2 | CRUD checks before all DML operations | TODO | Must audit all DML paths |
| 3.3 | FLS enforcement via `Security.stripInaccessible()` or `WITH SECURITY_ENFORCED` | TODO | Must audit all SOQL queries |
| 3.4 | No SOQL injection vulnerabilities | TODO | Must audit all dynamic queries (if any) |
| 3.5 | No hardcoded credentials or secrets | DONE | API keys stored in EncryptedText fields |
| 3.6 | No hardcoded org-specific IDs | TODO | Must audit all classes |
| 3.7 | No direct DML in loops | TODO | Must audit all classes |
| 3.8 | Proper error handling (no stack traces exposed) | TODO | Must audit error handling patterns |
| 3.9 | No use of `@SuppressWarnings` | TODO | Must verify |
| 3.10 | No `System.debug()` with sensitive data | TODO | Must audit all debug statements |
| 3.11 | LWC components follow CSP requirements | TODO | Must verify no `eval()` or `innerHTML` usage |
| 3.12 | VF pages use proper output encoding | TODO | Must verify `HTMLENCODE`/`JSENCODE` usage |
| 3.13 | VF CSRF protection evaluated | TODO | `confirmationTokenRequired` is `false` on both pages |

---

## 4. Test Coverage

| # | Item | Status | Notes |
|---|---|---|---|
| 4.1 | Minimum 75% code coverage (Salesforce requirement) | IN PROGRESS | Test classes exist: LoanMomentumAIServiceTest, LoanMomentumPrintControllerTest, TestDataFactory |
| 4.2 | All tests pass in clean scratch org | TODO | Must validate in clean environment |
| 4.3 | Test data factory provides complete test data | DONE | `TestDataFactory.cls` exists with its own test class |
| 4.4 | Negative test cases included | TODO | Must verify edge cases are covered |
| 4.5 | Bulk test cases included (200+ records) | TODO | Required for trigger testing |
| 4.6 | No `SeeAllData=true` in test classes | TODO | Must verify |
| 4.7 | Test classes cover all @AuraEnabled methods | TODO | Must verify coverage for all controllers |
| 4.8 | Callout mock tests for AI service | IN PROGRESS | LoanMomentumAIServiceTest exists -- must verify mock callouts |

---

## 5. Permission Sets and Security Model

| # | Item | Status | Notes |
|---|---|---|---|
| 5.1 | Permission sets reviewed for least privilege | DONE | See `PERMISSION_SET_REVIEW.md` |
| 5.2 | Phantom class reference resolved (`LoanMomentumActions`) | TODO | CRITICAL -- see PERMISSION_SET_REVIEW.md Finding 1 |
| 5.3 | View Only PS has explicit object read permissions | TODO | See PERMISSION_SET_REVIEW.md Finding 4 |
| 5.4 | AI object permissions added to both sets | TODO | See PERMISSION_SET_REVIEW.md Finding 5 |
| 5.5 | Configuration PS `modifyAllRecords` justified | TODO | See PERMISSION_SET_REVIEW.md Finding 2 |
| 5.6 | No profile modifications required (permission set only) | DONE | Access controlled entirely via permission sets |
| 5.7 | Custom permissions for feature gating | TODO | Recommended but not blocking |

---

## 6. Documentation

| # | Item | Status | Notes |
|---|---|---|---|
| 6.1 | Administrator Guide | DONE | `docs/ADMIN_GUIDE.md` |
| 6.2 | User Guide | DONE | `docs/USER_GUIDE.md` |
| 6.3 | Security Guide | DONE | `docs/SECURITY_GUIDE.md` |
| 6.4 | Release Notes | DONE | `docs/RELEASE_NOTES.md` |
| 6.5 | Known Limitations | DONE | `docs/KNOWN_LIMITATIONS.md` |
| 6.6 | Namespace Instructions | DONE | `NAMESPACE_INSTRUCTIONS.md` |
| 6.7 | API Version Report | DONE | `API_VERSION_REPORT.md` |
| 6.8 | Permission Set Review | DONE | `PERMISSION_SET_REVIEW.md` |
| 6.9 | AppExchange listing description | TODO | Marketing-ready description for listing page |
| 6.10 | AppExchange screenshots/video | TODO | UI screenshots for all 7 LWC components |
| 6.11 | Data Processing Agreement template | TODO | Required for AI provider integration |
| 6.12 | Installation guide (AppExchange format) | TODO | Condensed version of Admin Guide for listing |

---

## 7. AppExchange Listing Requirements

| # | Item | Status | Notes |
|---|---|---|---|
| 7.1 | Company profile on AppExchange Partner Portal | TODO | ABN AMRO partner profile |
| 7.2 | App logo (300x300 PNG) | TODO | |
| 7.3 | App banner image (1440x500 PNG) | TODO | |
| 7.4 | Screenshots (minimum 3, recommended 5+) | TODO | Comparison view, AI analysis, print pages, admin config |
| 7.5 | Demo video (optional but recommended) | TODO | 2-3 minute walkthrough |
| 7.6 | Short description (80 chars max) | TODO | |
| 7.7 | Long description (4000 chars max) | TODO | |
| 7.8 | Category selection | TODO | Financial Services, Analytics, AI |
| 7.9 | Pricing model defined | TODO | Free / Paid / Contact for pricing |
| 7.10 | Supported editions listed | TODO | Enterprise, Unlimited, Performance |
| 7.11 | Industry tags | TODO | Banking, Financial Services, Lending |

---

## 8. Security Review Submission

| # | Item | Status | Notes |
|---|---|---|---|
| 8.1 | Salesforce Security Review questionnaire completed | TODO | Available after package version creation |
| 8.2 | False positive documentation prepared | TODO | Document intentional `without sharing` usage (if any) |
| 8.3 | External service documentation | TODO | Document OpenAI/Azure integration |
| 8.4 | Source code scanner run (PMD/CheckMarx) | TODO | Required before submission |
| 8.5 | No high/critical findings in scanner results | TODO | Must resolve all findings |
| 8.6 | Package version created (managed, released) | TODO | Blocked on namespace registration |
| 8.7 | Installation tested in clean org | TODO | Must verify in fresh Enterprise Edition |
| 8.8 | Uninstallation tested | TODO | Verify clean removal |
| 8.9 | Push upgrade tested | TODO | For future version updates |

---

## 9. nCino-Specific Requirements

| # | Item | Status | Notes |
|---|---|---|---|
| 9.1 | nCino partner agreement | TODO | Required for nCino ecosystem apps |
| 9.2 | nCino compatibility testing | TODO | Test with minimum supported nCino version |
| 9.3 | LLC_BI dependency version locked | IN PROGRESS | Reference to version 2.4045 exists in RuntimeController meta |
| 9.4 | No modification of nCino standard objects | DONE | Only Lookup fields to `LLC_BI__Product_Package__c` |
| 9.5 | Trigger on nCino object documented | DONE | `ProductPackageBaselineCaptureTrigger` on `LLC_BI__Product_Package__c` |
| 9.6 | nCino field references validated | TODO | Must verify all referenced nCino fields exist in target version |

---

## 10. Pre-Submission Final Checks

| # | Item | Status | Notes |
|---|---|---|---|
| 10.1 | All metadata deploys successfully to clean scratch org | TODO | |
| 10.2 | All tests pass with 75%+ coverage | TODO | |
| 10.3 | No deprecated API usage | TODO | |
| 10.4 | All Remote Site Settings documented | TODO | OpenAI and Azure endpoints |
| 10.5 | Installation key set for package version | TODO | |
| 10.6 | Release notes finalized | DONE | `docs/RELEASE_NOTES.md` |
| 10.7 | Version number verified (1.0.0) | DONE | Configured in `sfdx-project.json` |
| 10.8 | Package description accurate | DONE | Set in `sfdx-project.json` |
| 10.9 | .forceignore file reviewed | TODO | Ensure test-only files excluded from package |
| 10.10 | No debug/dev-only code in package | TODO | Verify devMode references are clean |

---

## Progress Summary

| Category | Done | In Progress | TODO | Blocked | Total |
|---|---|---|---|---|---|
| 1. Org Setup | 0 | 0 | 6 | 0 | 6 |
| 2. Package Config | 2 | 0 | 5 | 0 | 7 |
| 3. Code Quality | 1 | 0 | 12 | 0 | 13 |
| 4. Test Coverage | 1 | 2 | 5 | 0 | 8 |
| 5. Permission Sets | 2 | 0 | 5 | 0 | 7 |
| 6. Documentation | 8 | 0 | 4 | 0 | 12 |
| 7. Listing | 0 | 0 | 11 | 0 | 11 |
| 8. Security Review | 0 | 0 | 9 | 0 | 9 |
| 9. nCino | 2 | 1 | 3 | 0 | 6 |
| 10. Final Checks | 2 | 0 | 8 | 0 | 10 |
| **TOTAL** | **18** | **3** | **68** | **0** | **89** |

**Overall Completion**: ~20% (18 of 89 items done)

---

## Critical Path to Submission

The following items are blocking and must be completed in order:

```
1. Register namespace (1.2)
      |
      v
2. Fix API version inconsistencies (2.3)
      |
      v
3. Resolve phantom permission set reference (5.2)
      |
      v
4. Complete security audit (3.1-3.12)
      |
      v
5. Achieve 75%+ test coverage (4.1-4.8)
      |
      v
6. Create managed package version (8.6)
      |
      v
7. Run source code scanner (8.4)
      |
      v
8. Test installation in clean org (8.7)
      |
      v
9. Submit for Security Review (8.1)
      |
      v
10. Create listing and publish (7.1-7.11)
```

**Estimated timeline**: 4-8 weeks (Security Review typically takes 2-6 weeks after submission).
