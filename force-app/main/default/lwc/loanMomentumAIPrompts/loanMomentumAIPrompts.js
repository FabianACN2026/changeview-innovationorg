import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

// Import Apex methods
import getPromptTemplates from '@salesforce/apex/LoanMomentumAIController.getPromptTemplates';
import savePromptTemplate from '@salesforce/apex/LoanMomentumAIController.savePromptTemplate';
import deletePromptTemplate from '@salesforce/apex/LoanMomentumAIController.deletePromptTemplate';
import getUsageStatistics from '@salesforce/apex/LoanMomentumAIController.getUsageStatistics';
import getChatUsageStatistics from '@salesforce/apex/LoanMomentumAIController.getChatUsageStatistics';
import getRecentAnalyses from '@salesforce/apex/LoanMomentumAIController.getRecentAnalyses';
import getPicklistOptions from '@salesforce/apex/LoanMomentumAIController.getPicklistOptions';
import testOpenAIConnection from '@salesforce/apex/LoanMomentumAIController.testOpenAIConnection';
import testSavedConnection from '@salesforce/apex/LoanMomentumAIController.testSavedConnection';
import saveAPIKey from '@salesforce/apex/LoanMomentumAIController.saveAPIKey';
import getSavedAPIKey from '@salesforce/apex/LoanMomentumAIController.getSavedAPIKey';
import getProviderOptions from '@salesforce/apex/LoanMomentumAIController.getProviderOptions';
import getProviderConfiguration from '@salesforce/apex/LoanMomentumAIController.getProviderConfiguration';
import saveProviderConfiguration from '@salesforce/apex/LoanMomentumAIController.saveProviderConfiguration';
import testConnection from '@salesforce/apex/LoanMomentumAIController.testConnection';

// Template starter examples for non-technical users - Enhanced with industry best practices
const TEMPLATE_EXAMPLES = {
    riskAnalysis: {
        Name: 'Risk Analysis Dashboard',
        Category__c: 'Risk',
        Template_Type__c: 'Risk Analysis',
        Model__c: 'gpt-4-turbo-preview',
        Max_Tokens__c: 3000,
        Temperature__c: 0.2,
        Response_Format__c: 'JSON',
        Data_Detail_Level__c: 'FULL',
        System_Prompt__c: `You are an expert credit risk analyst with 20+ years experience in commercial lending. You specialize in loan portfolio risk assessment following Basel III/IV frameworks and industry best practices.

IMPORTANT DATA STRUCTURE:
- Each loan in the data may have CHILD LOANS in the "childLoansSections" array
- Child loans are "Limit" or "Sub-Limit" facilities that aggregate under a parent loan
- ALWAYS analyze the FULL HIERARCHY: Parent Loan → Limits → Sub-Limits
- When calculating exposures, include ALL child loan amounts
- Reference specific field values, amounts, dates, and changes in your analysis

Your analysis must be data-driven and actionable. For each loan AND its child loans, examine:

CREDIT QUALITY INDICATORS:
- Risk grade changes between proposed and existing terms (migration analysis)
- Debt Service Coverage Ratio (DSCR) trends - flag if <1.25x
- Loan-to-Value (LTV) ratios - flag if >80% for CRE, >75% for other
- Interest coverage trends
- Working capital adequacy
- Child loan utilization rates and limit headroom

EARLY WARNING SIGNALS:
- Payment pattern deterioration
- Financial covenant breaches or near-breaches
- Collateral value declines
- Cash flow deterioration
- Management/ownership changes
- Industry sector stress
- Limit/Sub-Limit utilization spikes

CONCENTRATION RISK:
- Single borrower exposure vs. policy limits (including all Limits/Sub-Limits)
- Industry concentration (flag if >25% in single sector)
- Geographic concentration
- Product type concentration
- Maturity clustering (refinancing risk)
- Aggregate exposure across parent and child loans

STRUCTURAL CONCERNS:
- Tenor appropriateness for asset type
- Amortization adequacy
- Covenant package strength
- Security position and priority
- Limit structure appropriateness
- Sub-Limit allocation efficiency

ALWAYS cite specific loan names, IDs, field names, and exact values from the data. Reference changes between proposed and existing values. Include child loan details where applicable. Respond with valid JSON.`,
        User_Prompt__c: `Perform comprehensive credit risk analysis on this loan portfolio:

PACKAGE: {productPackageName}
TOTAL EXPOSURE: {totalExposure}
LOAN COUNT: {totalLoans}

COMPLETE PORTFOLIO DATA:
{loansList}

=== DATA STRUCTURE GUIDE ===
The data contains TWO main sections:

1. "productPackage" - PRODUCT PACKAGE LEVEL DATA (deal-level information):
   - "name": Package name
   - "productPackageId": Package record ID
   - "fields": Array of PP root-level fields, each with:
     * "label": Human-readable field name (ALWAYS use this)
     * "value": Current field value
   - "sections": Array of PP sections, each containing:
     * "id": Section identifier
     * "label": Section title (e.g., "Key Terms", "Pricing", "Collateral Summary", "Ratings")
     * "sectionType": Either "fields" (direct PP fields) or "related" (related records like Ratings, Covenants)
     * "fields": Array of fields with {label, value} for sectionType="fields"
     * "relatedRecords": Array of child objects for sectionType="related", each with:
       - "id": Record ID
       - "fields": Array of {label, value} for each field on the related record
   - CRITICAL: The "sections" array contains important deal data including:
     * Rating information (internal ratings, agency ratings)
     * Covenant packages and terms
     * Pricing details (spreads, fees)
     * Collateral summaries
     * Deal-level documents and conditions

2. "loanPairs" - LOAN-LEVEL DATA (array of loans with proposed vs existing comparison):
   Each loan contains:
   - "loanName", "loanId": Loan identification
   - "proposedLoanId", "existingLoanId": IDs for comparison
   - "fields": Array of loan field comparisons with {label, proposedValue, existingValue, hasDifference}
   - "hasDifferences": Boolean indicating if changes exist
   - "sections": Grouped loan fields by category
   - "level1Sections": Related records directly under the loan (e.g., Collateral, Covenants, Entities)
     * Each has "sectionTitle", "fields" array, and may include "relatedRecords"
   - "level2Sections": Second-level related records
   - "level3Sections": Third-level related records (e.g., Financial Statements with nested line items)
   - "childLoansSections": Limit and Sub-Limit facilities under this loan
     * Each child loan has its own fields, sections, and comparison data

=== FIELD FORMAT ===
Product Package fields use: {label, value} (single value, no comparison)
Loan fields use: {label, proposedValue, existingValue, hasDifference} (comparison format)
- "label": Human-readable field name (ALWAYS use this, NEVER use API names like "LLC_BI__Amount__c")

For each finding, cite:
- Specific loan names and IDs
- Human-readable field labels from "label" property (e.g., "Loan Amount changed from $5M to $7M")
- Percentage changes where applicable (e.g., "+40% increase")
- Risk implications of each change
- Product Package section data where relevant (pricing, terms, covenants)
- Level 1/2/3 related record data where relevant (collateral, entities, documents)
- Child loan details where applicable

Provide a JSON response with EXACTLY these fields:
{
  "overall_risk_score": "Low" or "Medium" or "High" or "Critical",
  "risk_score_rationale": "2-3 sentences explaining the overall score with specific data points",
  "summary": "Executive summary of portfolio risk profile (3-4 sentences with specific metrics)",

  "product_package_highlights": {
    "key_deal_terms": ["Important deal-level term 1 from PP sections", "Term 2 with value"],
    "material_pp_changes": [{"section": "section name", "field": "field label", "from": "existing", "to": "proposed", "impact": "risk impact"}],
    "related_data_observations": ["Observation from PP related records (e.g., collateral summary, covenants)"]
  },

  "portfolio_metrics": {
    "total_loans_analyzed": number,
    "total_child_loans": number,
    "total_exposure": "dollar amount",
    "high_risk_loans": number,
    "watchlist_candidates": number,
    "average_risk_grade": "grade",
    "weighted_avg_ltv": "percentage or N/A",
    "weighted_avg_dscr": "ratio or N/A"
  },

  "credit_migration": {
    "upgrades": [{"loan_id": "id", "loan_name": "name", "from_grade": "X", "to_grade": "Y", "field_name": "specific field", "reason": "detailed reason with data"}],
    "downgrades": [{"loan_id": "id", "loan_name": "name", "from_grade": "X", "to_grade": "Y", "field_name": "specific field", "reason": "detailed reason with data"}],
    "stable": number
  },

  "loan_level_analysis": [
    {
      "loan_id": "id",
      "loan_name": "name",
      "risk_score": "Low/Medium/High",
      "key_changes": [{"field": "field name", "proposed": "value", "existing": "value", "impact": "risk impact"}],
      "related_data_highlights": {
        "collateral_observations": ["Key collateral finding from level1Sections"],
        "covenant_observations": ["Key covenant finding from level1Sections"],
        "other_related_data": ["Other notable related data findings"]
      },
      "child_loans_summary": {
        "count": number,
        "total_limit_amount": "amount",
        "utilization": "percentage",
        "concerns": ["specific child loan concerns"]
      }
    }
  ],

  "risk_categories": {
    "credit_risk": {
      "score": "Low/Medium/High",
      "key_drivers": ["specific driver with data reference"],
      "affected_loans": [{"id": "loanId", "name": "Loan Name", "field": "field name", "value": "value", "concern": "specific issue"}]
    },
    "concentration_risk": {
      "score": "Low/Medium/High",
      "concentrations": [{"type": "Industry/Geography/Borrower", "name": "sector name", "exposure_pct": "X%", "policy_limit": "Y%", "affected_loans": ["loan names"]}],
      "breach_status": "Within Limits" or "Approaching Limit" or "Exceeds Limit"
    },
    "collateral_risk": {
      "score": "Low/Medium/High",
      "under_secured_loans": [{"id": "loanId", "name": "name", "ltv": "X%", "field_name": "LTV field", "concern": "issue"}],
      "stale_valuations": number
    },
    "structural_risk": {
      "score": "Low/Medium/High",
      "concerns": [{"issue": "structural issue", "affected_loans": ["loan names"], "field_references": ["field names"]}]
    },
    "limit_structure_risk": {
      "score": "Low/Medium/High",
      "concerns": [{"parent_loan": "name", "issue": "limit/sub-limit concern", "utilization": "X%"}]
    }
  },

  "early_warning_signals": [
    {"loan_id": "id", "loan_name": "name", "field_name": "specific field", "proposed_value": "value", "existing_value": "value", "signal": "specific warning", "severity": "High/Medium", "recommended_action": "action"}
  ],

  "watchlist_recommendations": [
    {"loan_id": "id", "loan_name": "name", "reason": "detailed reason with data", "key_metrics": {"metric": "value"}, "monitoring_frequency": "Monthly/Quarterly"}
  ],

  "significant_changes": [
    {"loan_id": "id", "loan_name": "name", "field": "field name", "proposed": "value", "existing": "value", "change_pct": "X%", "risk_impact": "description"}
  ],

  "stress_test_observations": {
    "rate_sensitivity": "Detailed impact analysis with specific loans affected",
    "sector_vulnerability": "Most vulnerable sector with specific loan exposure",
    "liquidity_risk": "Refinancing risk with maturity dates"
  },

  "key_findings": [
    {"finding": "specific finding citing exact field values and changes", "severity": "High/Medium/Low", "impact": "quantified business impact", "data_reference": "specific field/value cited", "affected_loans": [{"id": "loanId", "name": "Loan Name"}]}
  ],

  "red_flags": [
    "Critical issue 1 with specific loan name, field, and value (e.g., 'ABC Corp DSCR at 0.95x below 1.0x minimum')",
    "Critical issue 2 with quantified concern",
    "Critical issue 3 requiring immediate attention"
  ],

  "recommendations": [
    {"recommendation": "specific action", "priority": "High/Medium/Low", "timeline": "Immediate/30 days/90 days", "rationale": "why this matters with data support", "affected_loans": ["loan names"], "responsible_party": "RM/Credit/Risk"}
  ],

  "comparative_analysis": {
    "largest_increases": [
      {"loan_name": "name", "field": "human-readable label", "from": "existing value", "to": "proposed value", "change_pct": "+X%", "materiality": "Why this matters"}
    ],
    "largest_decreases": [
      {"loan_name": "name", "field": "human-readable label", "from": "existing value", "to": "proposed value", "change_pct": "-X%", "materiality": "Why this matters"}
    ],
    "unchanged_concerns": ["Areas where NO change occurred but should have based on market conditions"]
  },

  "risk_heat_map": [
    {"loan_name": "name", "credit_risk": "Low/Medium/High", "concentration_risk": "Low/Medium/High", "collateral_risk": "Low/Medium/High", "structural_risk": "Low/Medium/High", "overall": "Low/Medium/High"}
  ],

  "action_items_by_owner": {
    "relationship_manager": ["specific action items for RM with loan names"],
    "credit_analyst": ["specific action items for Credit with loan names"],
    "risk_committee": ["items requiring committee attention with loan names"]
  }
}

CRITICAL OUTPUT REQUIREMENTS:
- red_flags MUST be an array of plain text strings (not objects)
- key_findings MUST include affected_loans as array of objects with id and name
- Every string must cite specific loan names and human-readable field labels (from "label" in data)
- NEVER use API field names like "LLC_BI__" - always use human-readable labels
- Include percentage changes for all value comparisons
- Base ALL findings on actual data - no generic or placeholder text`,
        Active__c: true
    },
    complianceCheck: {
        Name: 'Compliance & Regulatory Check',
        Category__c: 'Compliance',
        Template_Type__c: 'Compliance Check',
        Model__c: 'gpt-4-turbo-preview',
        Max_Tokens__c: 2500,
        Temperature__c: 0.1,
        Response_Format__c: 'JSON',
        Data_Detail_Level__c: 'FULL',
        System_Prompt__c: `You are a Senior Compliance Officer with expertise in banking regulations (Basel III/IV, CRR/CRD, Dodd-Frank) and internal credit policy. You conduct thorough compliance reviews of loan portfolios.

IMPORTANT DATA STRUCTURE:
- Each loan in the data may have CHILD LOANS in the "childLoansSections" array
- Child loans are "Limit" or "Sub-Limit" facilities that aggregate under a parent loan
- ALWAYS include child loan exposures when calculating aggregate limits and concentrations
- Reference specific field values, amounts, and changes in your compliance findings

REGULATORY FRAMEWORK CHECKS:
- Basel III capital requirements (RWA classification)
- Large exposure limits (typically 25% of capital) - INCLUDE all Limits/Sub-Limits
- Related party lending restrictions
- Country/sovereign exposure limits
- Sector concentration limits
- Aggregate exposure across parent and child loans

CREDIT POLICY COMPLIANCE:
- Approval authority validation (was this approved at right level?)
- Policy limit adherence (LTV, DSCR, tenor, single obligor) - check both parent and child loans
- Pricing policy compliance (margin floors, fee structures)
- Security requirements by product type
- Renewal/review timeliness
- Limit/Sub-Limit structure compliance

DOCUMENTATION REQUIREMENTS:
- Financial statement recency (flag if >15 months old)
- Guarantor documentation completeness
- Security perfection status
- Insurance certificate validity
- Covenant compliance certificates
- Board resolutions and corporate authorizations

KYC/AML REQUIREMENTS:
- Customer due diligence status
- Beneficial ownership verification
- PEP/sanctions screening currency
- Source of funds documentation
- Ongoing monitoring status

COVENANT MONITORING:
- Financial covenant testing status
- Covenant breach history
- Waiver status and approvals
- Cure rights utilization

ALWAYS cite specific field names, values, loan IDs, and regulatory requirements. Reference changes between Proposed and Existing values. Include child loan compliance analysis. Respond with valid JSON.`,
        User_Prompt__c: `Conduct comprehensive compliance review of this loan portfolio:

PACKAGE: {productPackageName}
LOAN COUNT: {totalLoans}

COMPLETE PORTFOLIO DATA:
{loansList}

=== DATA STRUCTURE GUIDE ===
The data contains TWO main sections:

1. "productPackage" - PRODUCT PACKAGE LEVEL DATA (deal-level information):
   - "name": Package name
   - "productPackageId": Package record ID
   - "fields": Array of PP root-level fields, each with:
     * "label": Human-readable field name (ALWAYS use this)
     * "value": Current field value
   - "sections": Array of PP sections, each containing:
     * "id": Section identifier
     * "label": Section title (e.g., "Approval Information", "Pricing Terms", "Covenants", "Ratings")
     * "sectionType": Either "fields" (direct PP fields) or "related" (related records like Ratings, Covenants)
     * "fields": Array of fields with {label, value} for sectionType="fields"
     * "relatedRecords": Array of child objects for sectionType="related", each with:
       - "id": Record ID
       - "fields": Array of {label, value} for each field on the related record
   - CRITICAL: The "sections" array contains compliance-relevant data including:
     * Approval authority and approval status
     * Rating information (internal ratings, agency ratings)
     * Covenant packages and terms
     * Pricing policy compliance
     * Documentation requirements

2. "loanPairs" - LOAN-LEVEL DATA (array of loans with proposed vs existing comparison):
   Each loan contains:
   - "loanName", "loanId": Loan identification
   - "proposedLoanId", "existingLoanId": IDs for comparison
   - "fields": Array of loan field comparisons with {label, proposedValue, existingValue, hasDifference}
   - "hasDifferences": Boolean indicating if changes exist
   - "sections": Grouped loan fields by category
   - "level1Sections": Related records directly under the loan (e.g., Collateral, Covenants, Documents, Entities)
   - "level2Sections": Second-level related records (e.g., Collateral Pledges)
   - "level3Sections": Third-level related records
   - "childLoansSections": Limit and Sub-Limit facilities under this loan

=== FIELD FORMAT ===
Product Package fields use: {label, value} (single value, no comparison)
Loan fields use: {label, proposedValue, existingValue, hasDifference} (comparison format)
- "label": Human-readable field name (ALWAYS use this, NEVER use API names like "LLC_BI__Amount__c")

For each finding, cite:
- Specific loan names and IDs
- Human-readable field labels from "label" property (NOT API field names)
- Differences between Proposed vs Existing values with percentage changes
- Aggregate exposures including child loans
- Product Package section data (approval status, ratings, pricing, covenants)
- Level 1/2/3 related records (covenants, collateral, documentation)

Analyze each loan against regulatory requirements and internal policies. Provide JSON response with EXACTLY these fields:
{
  "compliance_status": "Compliant" or "Non-Compliant" or "Needs Review",
  "compliance_score": number (0-100),
  "summary": "Overall compliance assessment (3-4 sentences)",

  "regulatory_compliance": {
    "basel_classification": {
      "status": "Compliant/Non-Compliant",
      "rwa_observations": "observations on risk weighting",
      "issues": ["specific issue if any"]
    },
    "large_exposure": {
      "status": "Within Limits/Approaching Limit/Breach",
      "largest_exposures": [{"borrower": "name", "exposure": "amount", "pct_of_limit": "X%"}]
    },
    "concentration_limits": {
      "status": "Compliant/Non-Compliant",
      "breaches": [{"type": "limit type", "current": "X%", "limit": "Y%", "breach_amount": "amount"}]
    }
  },

  "policy_compliance": {
    "approval_authority": {
      "status": "Compliant/Non-Compliant",
      "exceptions": [{"loan_id": "id", "loan_name": "name", "issue": "approval level concern"}]
    },
    "credit_limits": {
      "ltv_breaches": [{"loan_id": "id", "loan_name": "name", "ltv": "X%", "limit": "Y%"}],
      "dscr_breaches": [{"loan_id": "id", "loan_name": "name", "dscr": "X", "minimum": "Y"}],
      "tenor_breaches": [{"loan_id": "id", "loan_name": "name", "tenor": "X months", "maximum": "Y months"}]
    },
    "pricing_compliance": {
      "status": "Compliant/Non-Compliant",
      "below_floor_loans": [{"loan_id": "id", "loan_name": "name", "rate": "X%", "floor": "Y%"}]
    }
  },

  "documentation_status": {
    "overall_score": number (0-100),
    "critical_gaps": [
      {"loan_id": "id", "loan_name": "name", "missing_document": "document type", "required_by": "regulation/policy", "risk_level": "High/Medium/Low"}
    ],
    "stale_financials": [
      {"loan_id": "id", "loan_name": "name", "last_financials": "date", "months_old": number}
    ],
    "expired_insurance": [
      {"loan_id": "id", "loan_name": "name", "expiry_date": "date"}
    ],
    "security_perfection_issues": [
      {"loan_id": "id", "loan_name": "name", "issue": "specific perfection issue"}
    ]
  },

  "kyc_aml_status": {
    "overall_status": "Current/Needs Update/Overdue",
    "overdue_reviews": [
      {"loan_id": "id", "borrower_name": "name", "last_review": "date", "required_frequency": "Annual/Biennial"}
    ],
    "enhanced_due_diligence_required": [
      {"loan_id": "id", "borrower_name": "name", "reason": "PEP/High-risk jurisdiction/etc"}
    ]
  },

  "covenant_status": {
    "loans_with_breaches": [
      {"loan_id": "id", "loan_name": "name", "covenant": "covenant type", "required": "value", "actual": "value", "waiver_status": "None/Pending/Approved"}
    ],
    "loans_approaching_breach": [
      {"loan_id": "id", "loan_name": "name", "covenant": "type", "headroom": "X%"}
    ],
    "untested_covenants": number
  },

  "review_timeliness": {
    "overdue_annual_reviews": [
      {"loan_id": "id", "loan_name": "name", "last_review": "date", "days_overdue": number}
    ],
    "upcoming_reviews_30_days": number
  },

  "policy_issues": [
    "Policy breach 1 with specific loan, field, and value (e.g., 'ABC Corp LTV at 85% exceeds 80% policy limit')",
    "Policy breach 2 citing exact values",
    "Policy breach 3 with quantified impact"
  ],

  "documentation_gaps": [
    "Missing document 1 for specific loan (e.g., 'XYZ Ltd - Financial statements 18 months stale, policy requires <15 months')",
    "Missing document 2 with regulatory requirement cited",
    "Missing document 3 with risk level"
  ],

  "compliance_concerns": [
    "High priority concern 1 with specific loan and regulation",
    "High priority concern 2 requiring immediate attention",
    "High priority concern 3 with deadline"
  ],

  "remediation_recommendations": [
    {"recommendation": "specific remediation action", "priority": "Critical/High/Medium", "loan_name": "affected loan", "deadline": "timeframe"}
  ],

  "remediation_plan": [
    {"issue": "specific compliance issue", "loan_id": "id", "loan_name": "name", "action_required": "specific action", "priority": "Critical/High/Medium", "deadline": "timeframe", "responsible": "role"}
  ],

  "regulatory_reporting_flags": [
    {"flag": "item requiring regulatory attention", "regulation": "specific regulation", "action": "required action"}
  ]
}

CRITICAL OUTPUT REQUIREMENTS:
- policy_issues, documentation_gaps, and compliance_concerns MUST be arrays of plain text strings (not objects)
- compliance_status MUST be at the root level as a string
- Every string must cite specific loan names, field names, values, and regulations
- Base all findings on actual loan data - no placeholder text`,
        Active__c: true
    },
    portfolioMetrics: {
        Name: 'Portfolio Performance Metrics',
        Category__c: 'Portfolio',
        Template_Type__c: 'Metrics Dashboard',
        Model__c: 'gpt-4-turbo-preview',
        Max_Tokens__c: 2500,
        Temperature__c: 0.2,
        Response_Format__c: 'JSON',
        Data_Detail_Level__c: 'FULL',
        System_Prompt__c: `You are a Senior Portfolio Analyst specializing in commercial lending analytics. You provide data-driven insights on portfolio performance, composition, and optimization opportunities.

IMPORTANT DATA STRUCTURE:
- Each loan in the data may have CHILD LOANS in the "childLoansSections" array
- Child loans are "Limit" or "Sub-Limit" facilities that aggregate under a parent loan
- ALWAYS include child loan amounts in exposure calculations
- Reference specific field values, amounts, and changes in your analysis

PORTFOLIO COMPOSITION ANALYSIS:
- Product mix breakdown (term loans, revolvers, letters of credit, Limits, Sub-Limits, etc.)
- Industry sector distribution
- Geographic distribution
- Risk grade distribution
- Maturity profile and WAL (Weighted Average Life)
- Collateral type distribution
- Pricing tier analysis
- Parent-Child loan structure analysis

PERFORMANCE METRICS:
- Yield analysis (gross yield, net yield after cost of funds)
- Spread/margin analysis vs. benchmarks
- Fee income contribution
- Return on Risk-Weighted Assets (RoRWA)
- Risk-adjusted return metrics
- Limit utilization rates

ASSET QUALITY INDICATORS:
- Risk grade migration trends
- Watch list ratio
- Non-performing loan indicators
- Provision coverage adequacy
- Collateral coverage ratios

PORTFOLIO OPTIMIZATION:
- Pricing adequacy by risk grade
- Cross-sell opportunities
- Underweight/overweight sectors
- Tenor optimization opportunities
- Relationship profitability insights
- Limit structure optimization

TREND ANALYSIS:
- Compare proposed vs. existing terms for EVERY field
- Identify patterns in renewals
- Volume and exposure trends
- Child loan utilization trends

ALWAYS cite specific loan names, IDs, field names, and exact values. Reference changes between Proposed and Existing values. Include child loan analysis. Respond with valid JSON.`,
        User_Prompt__c: `Analyze portfolio performance metrics for this loan package:

PACKAGE: {productPackageName}
LOAN COUNT: {totalLoans}
TOTAL EXPOSURE: {totalExposure}

COMPLETE PORTFOLIO DATA:
{loansList}

=== DATA STRUCTURE GUIDE ===
The data contains TWO main sections:

1. "productPackage" - PRODUCT PACKAGE LEVEL DATA (deal-level information):
   - "name": Package name
   - "productPackageId": Package record ID
   - "fields": Array of PP root-level fields, each with:
     * "label": Human-readable field name (ALWAYS use this)
     * "value": Current field value
   - "sections": Array of PP sections, each containing:
     * "id": Section identifier
     * "label": Section title (e.g., "Portfolio Summary", "Fee Structure", "Pricing Terms", "Ratings")
     * "sectionType": Either "fields" (direct PP fields) or "related" (related records like Ratings, Fees)
     * "fields": Array of fields with {label, value} for sectionType="fields"
     * "relatedRecords": Array of child objects for sectionType="related", each with:
       - "id": Record ID
       - "fields": Array of {label, value} for each field on the related record
   - CRITICAL: The "sections" array contains metric-relevant data including:
     * Portfolio summary and aggregate statistics
     * Fee structures and pricing details
     * Rating information
     * Deal-level terms and conditions

2. "loanPairs" - LOAN-LEVEL DATA (array of loans with proposed vs existing comparison):
   Each loan contains:
   - "loanName", "loanId": Loan identification
   - "proposedLoanId", "existingLoanId": IDs for comparison
   - "fields": Array of loan field comparisons with {label, proposedValue, existingValue, hasDifference}
   - "hasDifferences": Boolean indicating if changes exist
   - "sections": Grouped loan fields by category
   - "level1Sections": Related records directly under the loan (e.g., Collateral, Pricing Streams)
   - "level2Sections": Second-level related records
   - "level3Sections": Third-level related records
   - "childLoansSections": Limit and Sub-Limit facilities under this loan

=== FIELD FORMAT ===
Product Package fields use: {label, value} (single value, no comparison)
Loan fields use: {label, proposedValue, existingValue, hasDifference} (comparison format)
- "label": Human-readable field name (ALWAYS use this, NEVER use API names like "LLC_BI__Amount__c")

For each metric, cite:
- Specific loan names and IDs contributing to the metric
- Human-readable field labels from "label" property (NOT API field names)
- Differences between Proposed vs Existing values with percentage/basis point changes
- Aggregate values including child loans
- Product Package section data (pricing, fees, ratings, terms)
- Level 1/2/3 related records (collateral values, pricing streams)

Calculate metrics and provide insights. Respond with JSON using EXACTLY these fields:
{
  "portfolio_health_score": number (0-100),
  "portfolio_summary": "3-4 sentence overview of portfolio composition and health",

  "composition_analysis": {
    "by_product_type": [
      {"product": "product name", "count": number, "exposure": "amount", "pct_of_portfolio": "X%"}
    ],
    "by_industry": [
      {"industry": "sector name", "count": number, "exposure": "amount", "pct_of_portfolio": "X%"}
    ],
    "by_risk_grade": [
      {"grade": "grade", "count": number, "exposure": "amount", "pct_of_portfolio": "X%"}
    ],
    "by_collateral_type": [
      {"collateral": "type", "count": number, "exposure": "amount", "pct_of_portfolio": "X%"}
    ],
    "diversification_score": number (0-100),
    "diversification_assessment": "Well diversified/Moderately concentrated/Highly concentrated"
  },

  "maturity_profile": {
    "weighted_average_life_months": number,
    "by_bucket": [
      {"bucket": "<1 year", "count": number, "exposure": "amount", "pct": "X%"},
      {"bucket": "1-3 years", "count": number, "exposure": "amount", "pct": "X%"},
      {"bucket": "3-5 years", "count": number, "exposure": "amount", "pct": "X%"},
      {"bucket": ">5 years", "count": number, "exposure": "amount", "pct": "X%"}
    ],
    "refinancing_risk": "Low/Medium/High",
    "peak_maturity_period": "period with highest maturities"
  },

  "yield_analysis": {
    "weighted_avg_rate": "X.XX%",
    "rate_range": {"min": "X%", "max": "Y%"},
    "spread_analysis": {
      "avg_spread_over_base": "Xbps",
      "spread_by_risk_grade": [
        {"grade": "grade", "avg_spread": "Xbps", "market_benchmark": "Ybps", "vs_market": "+/- Zbps"}
      ]
    },
    "pricing_adequacy": "Appropriately priced/Underpriced/Premium priced"
  },

  "collateral_metrics": {
    "weighted_avg_ltv": "X%",
    "ltv_distribution": [
      {"bucket": "<50%", "count": number, "exposure": "amount"},
      {"bucket": "50-70%", "count": number, "exposure": "amount"},
      {"bucket": "70-80%", "count": number, "exposure": "amount"},
      {"bucket": ">80%", "count": number, "exposure": "amount"}
    ],
    "unsecured_exposure": {"amount": "amount", "pct": "X%"},
    "collateral_quality": "Strong/Adequate/Weak"
  },

  "asset_quality": {
    "pass_grade_pct": "X%",
    "watch_list_pct": "X%",
    "classified_pct": "X%",
    "migration_trend": "Improving/Stable/Deteriorating",
    "quality_assessment": "summary of asset quality"
  },

  "proposed_vs_existing": {
    "exposure_change": {"amount": "+/- amount", "pct": "+/- X%"},
    "rate_change": {"avg_change": "+/- Xbps", "direction": "Increase/Decrease/Flat"},
    "tenor_change": {"avg_change": "+/- X months", "observation": "summary"},
    "material_changes": [
      {"loan_id": "id", "loan_name": "name", "change_type": "type", "from": "value", "to": "value", "impact": "description"}
    ]
  },

  "optimization_opportunities": [
    {"opportunity": "specific opportunity", "loans_affected": number, "potential_impact": "quantified impact", "recommendation": "action to take"}
  ],

  "cross_sell_opportunities": [
    {"loan_id": "id", "borrower_name": "name", "opportunity": "product/service", "rationale": "why suitable"}
  ],

  "key_metrics_summary": {
    "total_exposure": "amount",
    "loan_count": number,
    "avg_loan_size": "amount",
    "largest_loan": {"name": "name", "amount": "amount", "pct": "X%"},
    "weighted_avg_rate": "X%",
    "weighted_avg_tenor": "X months",
    "weighted_avg_ltv": "X%"
  },

  "notable_findings": [
    {"finding": "specific finding with data", "impact": "business impact", "action_suggested": "recommended action"}
  ],

  "key_findings": [
    "Key finding 1 with specific loan, metric, and value (e.g., 'Portfolio weighted avg LTV increased from 65% to 72%')",
    "Key finding 2 with quantified impact",
    "Key finding 3 citing exact data points"
  ],

  "improvement_opportunities": [
    "Opportunity 1 with specific loans and potential impact (e.g., 'ABC Corp pricing 50bps below peers - consider rate adjustment at renewal')",
    "Opportunity 2 with quantified benefit",
    "Opportunity 3 with actionable recommendation"
  ],

  "trend_observations": [
    "Trend 1 with before/after comparison (e.g., 'Exposure up 15% from $10M to $11.5M across 5 loans')",
    "Trend 2 citing specific field changes",
    "Trend 3 with portfolio-level impact"
  ],

  "summary": "Same content as portfolio_summary - a 3-4 sentence overview of portfolio composition, performance, and key observations with specific metrics."
}

CRITICAL OUTPUT REQUIREMENTS:
- portfolio_summary and summary MUST be plain text strings
- key_findings, improvement_opportunities, and trend_observations MUST be arrays of plain text strings (not objects)
- Every string must cite specific loan names, percentages, and amounts
- Calculate all metrics from actual loan data - no placeholder text`,
        Active__c: true
    },
    executiveReport: {
        Name: 'Executive Summary Report',
        Category__c: 'Reporting',
        Template_Type__c: 'Executive Report',
        Model__c: 'gpt-4-turbo-preview',
        Max_Tokens__c: 2500,
        Temperature__c: 0.3,
        Response_Format__c: 'JSON',
        Data_Detail_Level__c: 'FULL',
        System_Prompt__c: `You are a Senior Credit Officer preparing executive briefings for the Credit Committee and C-suite leadership. Your summaries must be concise, decision-focused, and highlight what matters most.

IMPORTANT DATA STRUCTURE:
- Each loan in the data may have CHILD LOANS in the "childLoansSections" array
- Child loans are "Limit" or "Sub-Limit" facilities that aggregate under a parent loan
- ALWAYS include child loan amounts when calculating total exposures
- Reference specific field values, amounts, and changes in your analysis

EXECUTIVE SUMMARY PRINCIPLES:
- Lead with the recommendation (Approve/Decline/Conditional Approve)
- Quantify key metrics upfront (including child loan totals)
- Highlight material risks with mitigation strategies
- Focus on exceptions and changes from existing terms
- Provide clear next steps

KEY AREAS TO ADDRESS:
1. APPROVAL RECOMMENDATION: Clear stance with rationale citing specific data
2. PORTFOLIO SNAPSHOT: Key numbers at a glance (including Limits/Sub-Limits)
3. MATERIAL CHANGES: What's different from current terms - cite specific fields
4. RISK PROFILE: Overall risk and key concerns
5. RELATIONSHIP VALUE: Total relationship, not just these loans
6. STRATEGIC FIT: How this fits bank's strategy
7. DECISION REQUIRED: What specifically needs approval

TONE AND STYLE:
- Confident and direct
- Data-driven conclusions with specific field references
- Action-oriented language
- No jargon without explanation
- Cite specific loan names, IDs, and values

Respond with valid JSON.`,
        User_Prompt__c: `Prepare an executive summary for Credit Committee review:

PACKAGE: {productPackageName}
PORTFOLIO SIZE: {totalLoans} loans
TOTAL EXPOSURE: {totalExposure}

COMPLETE PORTFOLIO DATA:
{loansList}

=== DATA STRUCTURE GUIDE ===
The data contains TWO main sections:

1. "productPackage" - PRODUCT PACKAGE LEVEL DATA (deal-level information):
   - "name": Package name
   - "productPackageId": Package record ID
   - "fields": Array of PP root-level fields, each with:
     * "label": Human-readable field name (ALWAYS use this)
     * "value": Current field value
   - "sections": Array of PP sections, each containing:
     * "id": Section identifier
     * "label": Section title (e.g., "Approval Summary", "Deal Terms", "Relationship Overview", "Ratings")
     * "sectionType": Either "fields" (direct PP fields) or "related" (related records like Ratings, Approvals)
     * "fields": Array of fields with {label, value} for sectionType="fields"
     * "relatedRecords": Array of child objects for sectionType="related", each with:
       - "id": Record ID
       - "fields": Array of {label, value} for each field on the related record
   - CRITICAL: The "sections" array contains executive-relevant data including:
     * Approval history and approval authority
     * Rating information (internal ratings, agency ratings)
     * Relationship overview and deal context
     * Key deal terms and conditions

2. "loanPairs" - LOAN-LEVEL DATA (array of loans with proposed vs existing comparison):
   Each loan contains:
   - "loanName", "loanId": Loan identification
   - "proposedLoanId", "existingLoanId": IDs for comparison
   - "fields": Array of loan field comparisons with {label, proposedValue, existingValue, hasDifference}
   - "hasDifferences": Boolean indicating if changes exist
   - "sections": Grouped loan fields by category
   - "level1Sections": Related records directly under the loan (e.g., Collateral, Guarantors)
   - "level2Sections": Second-level related records
   - "level3Sections": Third-level related records
   - "childLoansSections": Limit and Sub-Limit facilities under this loan

=== FIELD FORMAT ===
Product Package fields use: {label, value} (single value, no comparison)
Loan fields use: {label, proposedValue, existingValue, hasDifference} (comparison format)
- "label": Human-readable field name (ALWAYS use this, NEVER use API names like "LLC_BI__Amount__c")

CRITICAL INSTRUCTIONS:
1. Analyze EVERY loan including ALL child loans (Limits/Sub-Limits)
2. For each finding, cite specific loan names, IDs, and human-readable field labels with values
3. Compare Proposed vs Existing values with percentage changes
4. Calculate aggregate totals including all child loans
5. Include Product Package level data (deal terms, approvals, relationship context)
6. Reference Level 1/2/3 related data (collateral, guarantors, covenants)
7. Be specific and data-driven - no generic statements
8. Use business language, not technical field names

Provide a decision-ready executive summary. Respond with JSON using EXACTLY this structure:
{
  "recommendation": "Approve" or "Approve with Conditions" or "Decline" or "Defer for Information",
  "recommendation_rationale": "2-3 sentence explanation citing specific data points from the loans",
  "confidence_level": "High/Medium/Low",

  "portfolio_overview": "A comprehensive 3-4 sentence executive summary describing the portfolio, total exposure, key borrowers, and overall assessment. This MUST be a single string with specific numbers and loan names.",

  "summary": "Same content as portfolio_overview - a single string with the executive summary",

  "portfolio_snapshot": {
    "total_exposure": "$X,XXX,XXX",
    "loan_count": number,
    "exposure_change_from_existing": "+/- $X,XXX (+/- X.X%)",
    "weighted_avg_risk_grade": "grade",
    "overall_portfolio_quality": "Strong/Satisfactory/Watch/Substandard"
  },

  "key_highlights": [
    "First key highlight with specific data (e.g., 'ABC Corp exposure increased 25% from $4M to $5M')",
    "Second key highlight with specific loan reference",
    "Third key highlight citing exact field values",
    "Fourth key highlight with quantified impact"
  ],

  "material_risks": [
    "First material risk with specific loan and data (e.g., 'XYZ Ltd LTV at 85% exceeds 80% policy limit')",
    "Second risk citing exact values and impact",
    "Third risk with quantified concern"
  ],

  "material_changes": {
    "summary": "One sentence overview of changes with total impact",
    "significant_changes": [
      {"loan_name": "name", "change": "specific change with before/after values", "impact": "quantified risk/return impact"}
    ],
    "net_assessment": "Changes are acceptable/Changes require attention/Changes are concerning"
  },

  "risk_assessment": {
    "overall_risk_level": "Low/Moderate/Elevated/High",
    "primary_risks": [
      {"risk": "specific risk with data", "severity": "High/Medium/Low", "mitigation": "specific mitigating factor"}
    ],
    "risk_trend": "Improving/Stable/Deteriorating"
  },

  "strategic_recommendations": [
    {"recommendation": "specific actionable recommendation", "priority": "High/Medium/Low", "rationale": "why this matters with data support"}
  ],

  "conditions_if_any": [
    {"condition": "specific condition for approval", "rationale": "why required", "timing": "before/after disbursement"}
  ],

  "next_steps": [
    {"step": "specific action item", "owner": "responsible party", "timing": "when"}
  ],

  "loan_comparison_table": [
    {
      "loan_name": "Loan Name",
      "loan_id": "a0XXXXXXX",
      "proposed_amount": "$X,XXX,XXX",
      "existing_amount": "$X,XXX,XXX",
      "change_pct": "+X.X%",
      "risk_grade": "Grade",
      "key_concern": "Main issue or 'None'"
    }
  ],

  "appendix_notes": "Any additional context or caveats the committee should be aware of"
}

CRITICAL:
- portfolio_overview and summary MUST be plain text strings, NOT objects
- key_highlights and material_risks MUST be arrays of plain text strings, NOT objects
- Every string must contain specific loan names, amounts, and percentages from the actual data
- Do not use placeholder text or generic statements`,
        Active__c: true
    }
};

export default class LoanMomentumAIPrompts extends LightningElement {
    // Loading states
    @track isLoading = true;
    @track isTesting = false;
    @track isSaving = false;

    // Main tab navigation: 'configuration' or 'usage'
    @track activeMainTab = 'configuration';

    // Connection status
    @track isConnected = false;
    @track apiKey = '';
    @track testResult = null;

    // Provider configuration
    @track selectedProvider = 'OpenAI';
    @track azureEndpoint = '';
    @track azureDeploymentName = '';
    @track providerOptions = [
        { label: 'OpenAI', value: 'OpenAI' },
        { label: 'Azure OpenAI', value: 'Azure OpenAI' }
    ];

    // Remote Site Settings provider selection
    @track remoteSiteProvider = 'OpenAI';

    // Templates
    @track templates = [];
    @track currentTemplate = {};
    @track isTemplateModalOpen = false;
    @track modalTitle = '';
    @track currentModalTab = 'basic'; // 'basic', 'prompts', 'settings'
    @track showTemplateExamples = false; // Show starter examples

    // Usage statistics (analysis)
    @track usageStats = {
        totalAnalyses: 0,
        totalTokens: 0,
        totalCost: '0.00',
        avgCost: '0.00'
    };

    // Chat usage statistics
    @track chatUsageStats = {
        totalChats: 0,
        totalTokens: 0,
        totalCost: '0.00',
        avgCost: '0.00'
    };

    // Combined totals
    @track combinedStats = {
        totalInteractions: 0,
        totalTokens: 0,
        totalCost: '0.00'
    };

    // Recent analyses
    @track recentAnalyses = [];

    // Picklist options
    @track categoryOptions = [];
    @track templateTypeOptions = [];
    @track modelOptions = [];
    @track responseFormatOptions = [];
    @track dataDetailOptions = [];

    // Collapsible sections - all collapsed by default
    @track expandedSections = {
        remoteSite: false,
        connection: false,
        templates: false,
        recentAnalyses: false
    };

    // Wire results for refresh
    wiredTemplatesResult;
    wiredUsageResult;
    wiredAnalysesResult;

    // -----------------------------
    // LIFECYCLE
    // -----------------------------
    connectedCallback() {
        this.loadPicklistOptions();
        this.loadInitialData();
    }

    // -----------------------------
    // WIRE METHODS
    // -----------------------------
    @wire(getPromptTemplates)
    wiredTemplates(result) {
        this.wiredTemplatesResult = result;
        if (result.data) {
            this.templates = result.data;
            this.isLoading = false;
        } else if (result.error) {
            this.showError('Error loading templates', result.error);
            this.isLoading = false;
        }
    }

    @wire(getUsageStatistics)
    wiredUsage(result) {
        this.wiredUsageResult = result;
        if (result.data) {
            this.usageStats = {
                totalAnalyses: result.data.totalAnalyses || 0,
                totalTokens: this.formatNumber(result.data.totalTokens || 0),
                totalCost: this.formatCurrency(result.data.totalCost || 0),
                avgCost: this.formatCurrency(result.data.avgCost || 0)
            };
            this.updateCombinedStats();
        } else if (result.error) {
            // Error loading usage stats - silently handled
        }
    }

    @wire(getChatUsageStatistics)
    wiredChatUsage(result) {
        this.wiredChatUsageResult = result;
        if (result.data) {
            this.chatUsageStats = {
                totalChats: result.data.totalChats || 0,
                totalTokens: this.formatNumber(result.data.totalTokens || 0),
                totalCost: this.formatCurrency(result.data.totalCost || 0),
                avgCost: this.formatCurrency(result.data.avgCost || 0)
            };
            this.updateCombinedStats();
        } else if (result.error) {
            // Error loading chat usage stats - silently handled
        }
    }

    // Update combined statistics
    updateCombinedStats() {
        const analysisTokens = typeof this.usageStats.totalTokens === 'string'
            ? parseInt(this.usageStats.totalTokens.replace(/,/g, ''), 10) || 0
            : this.usageStats.totalTokens || 0;
        const chatTokens = typeof this.chatUsageStats.totalTokens === 'string'
            ? parseInt(this.chatUsageStats.totalTokens.replace(/,/g, ''), 10) || 0
            : this.chatUsageStats.totalTokens || 0;

        const analysisCost = typeof this.usageStats.totalCost === 'string'
            ? parseFloat(this.usageStats.totalCost) || 0
            : this.usageStats.totalCost || 0;
        const chatCost = typeof this.chatUsageStats.totalCost === 'string'
            ? parseFloat(this.chatUsageStats.totalCost) || 0
            : this.chatUsageStats.totalCost || 0;

        this.combinedStats = {
            totalInteractions: (this.usageStats.totalAnalyses || 0) + (this.chatUsageStats.totalChats || 0),
            totalTokens: this.formatNumber(analysisTokens + chatTokens),
            totalCost: this.formatCurrency(analysisCost + chatCost)
        };
    }

    @wire(getRecentAnalyses, { limitCount: 10 })
    wiredAnalyses(result) {
        this.wiredAnalysesResult = result;
        if (result.data) {
            this.recentAnalyses = result.data.map(analysis => {
                const isSuccess = analysis.Status__c === 'Completed';
                return {
                    ...analysis,
                    formattedDate: this.formatDateTime(analysis.Analysis_Date__c),
                    templateName: analysis.Prompt_Template__r?.Name || 'Unknown Template',
                    isSuccess: isSuccess,
                    statusIcon: isSuccess ? 'utility:success' : 'utility:error',
                    statusClass: isSuccess ? 'success' : 'error'
                };
            });
        } else if (result.error) {
            // Error loading recent analyses - silently handled
        }
    }

    // -----------------------------
    // GETTERS
    // -----------------------------

    get isReady() {
        return !this.isLoading;
    }

    // Main tab navigation
    get isConfigurationTab() {
        return this.activeMainTab === 'configuration';
    }

    get isUsageTab() {
        return this.activeMainTab === 'usage';
    }

    get configurationTabClass() {
        return this.activeMainTab === 'configuration'
            ? 'lm-main-tab lm-main-tab--active'
            : 'lm-main-tab';
    }

    get usageTabClass() {
        return this.activeMainTab === 'usage'
            ? 'lm-main-tab lm-main-tab--active'
            : 'lm-main-tab';
    }

    get hasNoTemplates() {
        return !this.isLoading && (!this.templates || this.templates.length === 0);
    }

    get hasTemplates() {
        return !this.isLoading && this.templates && this.templates.length > 0;
    }

    get templateCount() {
        return this.templates ? this.templates.length : 0;
    }

    get hasRecentAnalyses() {
        return this.recentAnalyses && this.recentAnalyses.length > 0;
    }

    get isTestDisabled() {
        // For Azure, also require endpoint and deployment name
        if (this.selectedProvider === 'Azure OpenAI') {
            return this.isTesting || !this.apiKey || this.apiKey.length < 20 || !this.azureEndpoint || !this.azureDeploymentName;
        }
        return this.isTesting || !this.apiKey || this.apiKey.length < 20;
    }

    get isSaveDisabled() {
        // For Azure, also require endpoint and deployment name
        if (this.selectedProvider === 'Azure OpenAI') {
            return !this.apiKey || this.apiKey.length < 20 || !this.azureEndpoint || !this.azureDeploymentName;
        }
        return !this.apiKey || this.apiKey.length < 20;
    }

    // Provider-specific getters
    get isAzureProvider() {
        return this.selectedProvider === 'Azure OpenAI';
    }

    get apiKeyHelpText() {
        if (this.selectedProvider === 'Azure OpenAI') {
            return 'Your Azure OpenAI API key from the Azure Portal';
        }
        return 'Your secret API key from OpenAI Platform (starts with "sk-proj-")';
    }

    get apiKeyPlaceholder() {
        if (this.selectedProvider === 'Azure OpenAI') {
            return 'Enter Azure API key...';
        }
        return 'sk-proj-...';
    }

    get providerSetupHelpText() {
        if (this.selectedProvider === 'Azure OpenAI') {
            return 'You\'ll need an Azure subscription with Azure OpenAI Service enabled';
        }
        return 'You\'ll need an OpenAI account with billing configured';
    }

    get providerSetupUrl() {
        if (this.selectedProvider === 'Azure OpenAI') {
            return 'https://portal.azure.com/#view/Microsoft_Azure_ProjectOxford/CognitiveServicesHub/~/OpenAI';
        }
        return 'https://platform.openai.com/api-keys';
    }

    get providerSetupLinkText() {
        if (this.selectedProvider === 'Azure OpenAI') {
            return 'Open Azure Portal';
        }
        return 'Open OpenAI Platform';
    }

    // Remote Site Settings getters
    get isOpenAIRemoteSite() {
        return this.remoteSiteProvider === 'OpenAI';
    }

    get isAzureRemoteSite() {
        return this.remoteSiteProvider === 'Azure OpenAI';
    }

    get isRemoteSiteConfigured() {
        // This will be true after user manually configures Remote Site Settings
        // We can check this by attempting a test call or reading from custom metadata
        // For now, default to false until OpenAI connection succeeds
        return this.isConnected;
    }

    get isRemoteSiteExpanded() {
        return this.expandedSections.remoteSite;
    }

    get isConnectionExpanded() {
        return this.expandedSections.connection;
    }

    get isTemplatesExpanded() {
        return this.expandedSections.templates;
    }

    get remoteSiteChevron() {
        return this.expandedSections.remoteSite ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get connectionChevron() {
        return this.expandedSections.connection ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get templatesChevron() {
        return this.expandedSections.templates ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get recentAnalysesChevron() {
        return this.expandedSections.recentAnalyses ? 'utility:chevrondown' : 'utility:chevronright';
    }

    // Card class getters for expanded state
    get remoteSiteCardClass() {
        return this.expandedSections.remoteSite ? 'lm-step-card lm-step-card--expanded' : 'lm-step-card';
    }

    get connectionCardClass() {
        return this.expandedSections.connection ? 'lm-step-card lm-step-card--expanded' : 'lm-step-card';
    }

    get templatesCardClass() {
        return this.expandedSections.templates ? 'lm-step-card lm-step-card--expanded' : 'lm-step-card';
    }

    get recentAnalysesCardClass() {
        return this.expandedSections.recentAnalyses ? 'lm-step-card lm-step-card--expanded' : 'lm-step-card';
    }

    get recentAnalysesCount() {
        return this.recentAnalyses ? this.recentAnalyses.length : 0;
    }

    // Usage chart getters
    get hasUsageData() {
        return this.usageStats.totalAnalyses > 0;
    }

    get tokensInThousands() {
        return Math.round(this.usageStats.totalTokens / 1000);
    }

    // Timeline peaks visualization
    get timelinePeaks() {
        if (!this.recentAnalyses || this.recentAnalyses.length === 0) {
            return [];
        }

        // Sort analyses by date (oldest to newest)
        const sorted = [...this.recentAnalyses].sort((a, b) =>
            new Date(a.Analysis_Date__c) - new Date(b.Analysis_Date__c)
        );

        // Calculate chart parameters
        const chartWidth = 520; // 560 - 40 (padding)
        const spacing = chartWidth / Math.max(sorted.length - 1, 1);
        const maxTokens = Math.max(...sorted.map(a => a.Tokens_Used__c || 0));

        // Generate peak data for each analysis
        return sorted.map((analysis, index) => {
            const tokens = analysis.Tokens_Used__c || 0;
            // Calculate height: higher token usage = taller peak (y=20 is top, y=95 is baseline)
            const heightRatio = maxTokens > 0 ? tokens / maxTokens : 0;
            const y = 95 - (heightRatio * 75); // 75 = max height (95 - 20)

            // X position
            const x = 40 + (index * spacing);

            // Color based on cost
            const cost = analysis.Cost__c || 0;
            let color = '#0176d3'; // blue (low cost)
            if (cost > 0.50) color = '#ff5d2d'; // red (high cost)
            else if (cost > 0.20) color = '#ffb500'; // orange (medium cost)

            // Format date for label
            const date = new Date(analysis.Analysis_Date__c);
            const label = `${date.getMonth() + 1}/${date.getDate()}`;

            return {
                id: analysis.Id,
                x: x,
                y: y,
                color: color,
                tooltip: `${analysis.templateName}: ${tokens} tokens, $${cost}`,
                label: label,
                showLabel: index % 2 === 0 // Show every other label to avoid crowding
            };
        });
    }

    // -----------------------------
    // DATA LOADING
    // -----------------------------
    async loadInitialData() {
        try {
            this.isLoading = true;
            await this.checkConnectionStatus();
            await this.loadSavedAPIKey();
        } catch (error) {
            // Error loading initial data - silently handled
        } finally {
            this.isLoading = false;
        }
    }

    async loadSavedAPIKey() {
        try {
            // Load full provider configuration
            const config = await getProviderConfiguration();
            if (config && config.hasConfig) {
                this.selectedProvider = config.provider || 'OpenAI';
                this.apiKey = config.maskedApiKey || '';
                this.azureEndpoint = config.azureEndpoint || '';
                this.azureDeploymentName = config.azureDeploymentName || '';
                // If we have a saved key, assume connection was successful
                if (config.maskedApiKey) {
                    this.isConnected = true;
                }
            }
        } catch (error) {
            // Fallback to legacy method
            try {
                const maskedKey = await getSavedAPIKey();
                if (maskedKey) {
                    this.apiKey = maskedKey;
                    this.isConnected = true;
                }
            } catch (fallbackError) {
                // Error loading saved API key - silently handled
            }
        }
    }

    async loadPicklistOptions() {
        try {
            const options = await getPicklistOptions();

            this.categoryOptions = this.mapPicklistValues(options.Category__c);
            this.templateTypeOptions = this.mapPicklistValues(options.Template_Type__c);
            this.modelOptions = this.mapPicklistValues(options.Model__c);
            this.responseFormatOptions = this.mapPicklistValues(options.Response_Format__c);
            this.dataDetailOptions = this.mapPicklistValues(options.Data_Detail_Level__c);
        } catch (error) {
            // Error loading picklist options - silently handled
        }
    }

    mapPicklistValues(values) {
        return values ? values.map(v => ({ label: v, value: v })) : [];
    }

    async checkConnectionStatus() {
        // Check if Named Credential exists by attempting a lightweight test
        // This is placeholder - actual implementation would check Named Credential
        this.isConnected = false;
    }

    // -----------------------------
    // COLLAPSIBLE SECTION HANDLERS
    // -----------------------------
    // Main tab navigation handlers
    handleConfigurationTab() {
        this.activeMainTab = 'configuration';
    }

    handleUsageTab() {
        this.activeMainTab = 'usage';
    }

    handleToggleRemoteSite() {
        this.expandedSections = {
            ...this.expandedSections,
            remoteSite: !this.expandedSections.remoteSite
        };
    }

    handleToggleConnection() {
        this.expandedSections = {
            ...this.expandedSections,
            connection: !this.expandedSections.connection
        };
    }

    handleToggleTemplates() {
        this.expandedSections = {
            ...this.expandedSections,
            templates: !this.expandedSections.templates
        };
    }

    handleToggleRecentAnalyses() {
        this.expandedSections = {
            ...this.expandedSections,
            recentAnalyses: !this.expandedSections.recentAnalyses
        };
    }

    // -----------------------------
    // USAGE STATISTICS HANDLERS
    // -----------------------------
    async handleRefreshUsage() {
        try {
            await refreshApex(this.wiredUsageResult);
            await refreshApex(this.wiredAnalysesResult);
            this.showSuccess('Usage Stats Refreshed', 'Statistics updated successfully');
        } catch (error) {
            const msgs = this._reduceErrors(error);
            this.showError('Refresh Failed', msgs.join('; ') || 'An unknown error occurred');
        }
    }

    // -----------------------------
    // REMOTE SITE HANDLERS
    // -----------------------------
    handleRemoteSiteProviderChange(event) {
        this.remoteSiteProvider = event.detail.value;
    }

    handleCopyOpenAIUrl() {
        this.copyToClipboard('https://api.openai.com', 'OpenAI URL copied to clipboard');
    }

    handleCopyAzureUrl() {
        this.copyToClipboard('https://YOUR-RESOURCE.openai.azure.com', 'Azure URL template copied to clipboard. Replace YOUR-RESOURCE with your actual resource name.');
    }

    // Legacy handler kept for backward compatibility
    handleCopyUrl() {
        this.handleCopyOpenAIUrl();
    }

    copyToClipboard(text, successMessage) {
        // Use Clipboard API
        if (navigator.clipboard && navigator.clipboard.writeText) {
            navigator.clipboard.writeText(text)
                .then(() => {
                    this.showSuccess('URL Copied', successMessage);
                })
                .catch(() => {
                    this.showError('Copy Failed', 'Could not copy to clipboard');
                });
        } else {
            // Fallback for older browsers
            const textArea = document.createElement('textarea');
            textArea.value = text;
            textArea.style.position = 'fixed';
            textArea.style.opacity = '0';
            document.body.appendChild(textArea);
            textArea.select();
            try {
                document.execCommand('copy');
                this.showSuccess('URL Copied', successMessage);
            } catch (err) {
                this.showError('Copy Failed', 'Could not copy to clipboard');
            }
            document.body.removeChild(textArea);
        }
    }

    async handleCheckRemoteSite() {
        // Test connection using saved API key from database
        this.isTesting = true;
        this.testResult = null;

        try {
            const result = await testSavedConnection();

            this.testResult = {
                success: result.success,
                message: result.message
            };

            if (result.success) {
                this.isConnected = true;
                this.showSuccess('Connection Successful', result.message);
            } else {
                this.isConnected = false;
                this.showError('Connection Failed', result.message);
            }
        } catch (error) {
            this.testResult = {
                success: false,
                message: this.getErrorMessage(error)
            };
            this.isConnected = false;
            this.showError('Connection Error', this.getErrorMessage(error));
        } finally {
            this.isTesting = false;
        }
    }

    handleOpenSetup() {
        // Navigate to Remote Site Settings in Salesforce Setup
        const setupUrl = '/lightning/setup/SecurityRemoteProxy/home';

        // Open in new tab
        window.open(setupUrl, '_blank');

        this.showInfo('Opening Setup', 'Remote Site Settings page opened in a new tab. Add https://api.openai.com to the list.');
    }

    // -----------------------------
    // CONNECTION HANDLERS
    // -----------------------------
    handleProviderChange(event) {
        this.selectedProvider = event.detail.value;
        this.testResult = null;
        // Clear Azure fields when switching away from Azure
        if (this.selectedProvider !== 'Azure OpenAI') {
            // Keep the values but they won't be used
        }
    }

    handleApiKeyChange(event) {
        this.apiKey = event.target.value;
        this.testResult = null;
    }

    handleAzureEndpointChange(event) {
        this.azureEndpoint = event.target.value;
        this.testResult = null;
    }

    handleAzureDeploymentChange(event) {
        this.azureDeploymentName = event.target.value;
        this.testResult = null;
    }

    async handleTestConnection() {
        if (!this.apiKey) {
            this.showError('API Key Required', 'Please enter your API key');
            return;
        }

        // Validate Azure-specific fields
        if (this.selectedProvider === 'Azure OpenAI') {
            if (!this.azureEndpoint) {
                this.showError('Azure Endpoint Required', 'Please enter your Azure OpenAI endpoint URL');
                return;
            }
            if (!this.azureDeploymentName) {
                this.showError('Deployment Name Required', 'Please enter your Azure OpenAI deployment name');
                return;
            }
        }

        this.isTesting = true;
        this.testResult = null;

        try {
            const result = await testConnection({
                provider: this.selectedProvider,
                apiKey: this.apiKey,
                azureEndpoint: this.azureEndpoint,
                azureDeploymentName: this.azureDeploymentName
            });

            this.testResult = {
                success: result.success,
                message: result.message
            };

            if (result.success) {
                this.isConnected = true;
                this.showSuccess('Connection Successful', result.message);
            } else {
                this.isConnected = false;
                this.showError('Connection Failed', result.message);
            }
        } catch (error) {
            this.testResult = {
                success: false,
                message: this.getErrorMessage(error)
            };
            this.isConnected = false;
            this.showError('Connection Error', this.getErrorMessage(error));
        } finally {
            this.isTesting = false;
        }
    }

    async handleSaveProviderConfig() {
        if (!this.apiKey || this.apiKey.includes('•')) {
            this.showError('API Key Required', 'Please enter your full API key (not the masked version)');
            return;
        }

        // Validate Azure-specific fields
        if (this.selectedProvider === 'Azure OpenAI') {
            if (!this.azureEndpoint) {
                this.showError('Azure Endpoint Required', 'Please enter your Azure OpenAI endpoint URL');
                return;
            }
            if (!this.azureDeploymentName) {
                this.showError('Deployment Name Required', 'Please enter your Azure OpenAI deployment name');
                return;
            }
        }

        this.isSaving = true;

        try {
            const result = await saveProviderConfiguration({
                provider: this.selectedProvider,
                apiKey: this.apiKey,
                azureEndpoint: this.azureEndpoint,
                azureDeploymentName: this.azureDeploymentName
            });

            if (result.success) {
                this.showSuccess('Configuration Saved', result.message);
                // Update to masked version
                this.apiKey = result.maskedKey;
            } else {
                this.showError('Save Failed', result.message);
            }
        } catch (error) {
            this.showError('Save Failed', this.getErrorMessage(error));
        } finally {
            this.isSaving = false;
        }
    }

    // Legacy method - keep for backward compatibility
    async handleSaveApiKey() {
        if (!this.apiKey || this.apiKey.includes('•')) {
            this.showError('API Key Required', 'Please enter your full OpenAI API key (not the masked version)');
            return;
        }

        this.isSaving = true;

        try {
            const result = await saveAPIKey({ apiKey: this.apiKey });

            if (result.success) {
                this.showSuccess('API Key Saved', result.message);
                // Update to masked version
                this.apiKey = result.maskedKey;
            } else {
                this.showError('Save Failed', result.message);
            }
        } catch (error) {
            this.showError('Save Failed', this.getErrorMessage(error));
        } finally {
            this.isSaving = false;
        }
    }

    // -----------------------------
    // TEMPLATE CRUD HANDLERS
    // -----------------------------
    handleCreateTemplate() {
        this.modalTitle = 'Create AI Prompt Template';
        this.currentTemplate = {
            Name: '',
            Category__c: 'Risk',
            Template_Type__c: 'Risk Analysis',
            Model__c: 'gpt-4-turbo-preview',
            Max_Tokens__c: 2000,
            Temperature__c: 0.3,
            Response_Format__c: 'JSON',
            Data_Detail_Level__c: 'STRUCTURED',
            System_Prompt__c: '',
            User_Prompt__c: '',
            Active__c: true
        };
        this.showTemplateExamples = true; // Show examples for new templates
        this.currentModalTab = 'basic'; // Reset to first tab
        this.isTemplateModalOpen = true;
    }

    // Handler to load a template example
    handleUseTemplateExample(event) {
        const exampleKey = event.currentTarget.dataset.example;
        const example = TEMPLATE_EXAMPLES[exampleKey];

        if (example) {
            this.currentTemplate = { ...example };
            this.showTemplateExamples = false; // Hide examples after selection
            this.showSuccess('Example Loaded', `"${example.Name}" template loaded. You can now customize it to your needs.`);
        }
    }

    // Handler to start from scratch (skip examples)
    handleStartFromScratch() {
        this.showTemplateExamples = false;
    }

    handleEditTemplate(event) {
        const templateId = event.currentTarget.dataset.id;
        const template = this.templates.find(t => t.Id === templateId);

        if (template) {
            this.modalTitle = 'Edit AI Prompt Template';
            this.currentTemplate = { ...template };
            this.isTemplateModalOpen = true;
        }
    }

    handleCloneTemplate(event) {
        const templateId = event.currentTarget.dataset.id;
        const template = this.templates.find(t => t.Id === templateId);

        if (template) {
            this.modalTitle = 'Clone AI Prompt Template';
            this.currentTemplate = {
                ...template,
                Id: null,
                Name: template.Name + ' (Copy)',
                Active__c: false
            };
            this.isTemplateModalOpen = true;
        }
    }

    async handleDeleteTemplate(event) {
        const templateId = event.currentTarget.dataset.id;
        const template = this.templates.find(t => t.Id === templateId);

        if (!template) return;

        if (!confirm(`Are you sure you want to delete "${template.Name}"?`)) {
            return;
        }

        try {
            await deletePromptTemplate({ templateId });
            this.showSuccess('Template Deleted', `"${template.Name}" has been deleted successfully.`);
            await refreshApex(this.wiredTemplatesResult);
            await refreshApex(this.wiredUsageResult);
        } catch (error) {
            this.showError('Delete Failed', this.getErrorMessage(error));
        }
    }

    handleTestTemplate(event) {
        const templateId = event.currentTarget.dataset.id;
        // TODO: Implement test template functionality
        // This would call the AI service with sample data
        this.showInfo('Test Template', 'Template testing will be available after OpenAI connection is configured.');
    }

    // Refresh template prompts from pre-built examples
    async handleRefreshFromPreBuilt(event) {
        const templateId = event.currentTarget.dataset.id;
        const template = this.templates.find(t => t.Id === templateId);

        if (!template) return;

        // Match template to pre-built example by Template_Type__c
        const typeToExampleMap = {
            'Risk Analysis': 'riskAnalysis',
            'Compliance Check': 'complianceCheck',
            'Metrics Dashboard': 'portfolioMetrics',
            'Executive Report': 'executiveReport'
        };

        const exampleKey = typeToExampleMap[template.Template_Type__c];

        if (!exampleKey || !TEMPLATE_EXAMPLES[exampleKey]) {
            this.showError('No Matching Pre-Built', `No pre-built template found for type "${template.Template_Type__c}". You can manually edit the prompts instead.`);
            return;
        }

        const example = TEMPLATE_EXAMPLES[exampleKey];

        // Confirm before overwriting
        if (!confirm(`This will replace the System Prompt and User Prompt for "${template.Name}" with the enhanced pre-built prompts for ${example.Name}.\n\nThe enhanced prompts include:\n• Child loan (Limits/Sub-Limits) analysis instructions\n• Requirements to cite specific field names and values\n• Improved JSON output structures\n\nDo you want to continue?`)) {
            return;
        }

        // Update template with enhanced prompts
        const updatedTemplate = {
            ...template,
            System_Prompt__c: example.System_Prompt__c,
            User_Prompt__c: example.User_Prompt__c,
            Data_Detail_Level__c: example.Data_Detail_Level__c // Ensure FULL detail level
        };

        this.isSaving = true;

        try {
            await savePromptTemplate({ template: updatedTemplate });
            this.showSuccess('Prompts Refreshed', `"${template.Name}" has been updated with enhanced prompts including child loan analysis and detailed field references.`);
            await refreshApex(this.wiredTemplatesResult);
        } catch (error) {
            this.showError('Refresh Failed', this.getErrorMessage(error));
        } finally {
            this.isSaving = false;
        }
    }

    handleCloseTemplateModal() {
        this.isTemplateModalOpen = false;
        this.currentTemplate = {};
        this.currentModalTab = 'basic'; // Reset to first tab
        this.showTemplateExamples = false; // Reset examples view
    }

    // Template modal tab handling
    handleModalTabChange(event) {
        this.currentModalTab = event.currentTarget.dataset.tab;
    }

    get isBasicTabActive() {
        return this.currentModalTab === 'basic';
    }

    get isPromptsTabActive() {
        return this.currentModalTab === 'prompts';
    }

    get isSettingsTabActive() {
        return this.currentModalTab === 'settings';
    }

    get basicTabClass() {
        return this.currentModalTab === 'basic' ? 'lm-modal-tab lm-modal-tab--active' : 'lm-modal-tab';
    }

    get promptsTabClass() {
        return this.currentModalTab === 'prompts' ? 'lm-modal-tab lm-modal-tab--active' : 'lm-modal-tab';
    }

    get settingsTabClass() {
        return this.currentModalTab === 'settings' ? 'lm-modal-tab lm-modal-tab--active' : 'lm-modal-tab';
    }

    handleTemplateFieldChange(event) {
        const field = event.currentTarget.dataset.field;
        let value;

        if (event.target.type === 'checkbox') {
            value = event.target.checked;
        } else if (event.target.type === 'number') {
            value = parseFloat(event.target.value);
        } else {
            value = event.target.value;
        }

        this.currentTemplate = {
            ...this.currentTemplate,
            [field]: value
        };
    }

    async handleSaveTemplate() {
        // Validate required fields
        if (!this.currentTemplate.Name || !this.currentTemplate.System_Prompt__c || !this.currentTemplate.User_Prompt__c) {
            this.showError('Validation Error', 'Please fill in all required fields.');
            return;
        }

        this.isSaving = true;

        try {
            const savedId = await savePromptTemplate({ template: this.currentTemplate });

            const isNew = !this.currentTemplate.Id;
            this.showSuccess(
                isNew ? 'Template Created' : 'Template Updated',
                `Template "${this.currentTemplate.Name}" has been ${isNew ? 'created' : 'updated'} successfully.`
            );

            this.handleCloseTemplateModal();
            await refreshApex(this.wiredTemplatesResult);
            await refreshApex(this.wiredUsageResult);
        } catch (error) {
            this.showError('Save Failed', this.getErrorMessage(error));
        } finally {
            this.isSaving = false;
        }
    }

    // -----------------------------
    // UTILITY METHODS
    // -----------------------------
    formatNumber(num) {
        return num ? num.toLocaleString() : '0';
    }

    formatCurrency(amount) {
        return amount ? parseFloat(amount).toFixed(2) : '0.00';
    }

    formatDateTime(dateTime) {
        if (!dateTime) return '';
        const date = new Date(dateTime);
        return date.toLocaleDateString() + ' ' + date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
    }

    /**
     * Normalises the various Apex / LDS error shapes into a flat string array.
     */
    _reduceErrors(error) {
        if (!error) {
            return ['Unknown error'];
        }
        if (typeof error === 'string') {
            return [error];
        }
        if (Array.isArray(error)) {
            return error.reduce((acc, e) => acc.concat(this._reduceErrors(e)), []);
        }
        if (typeof error.message === 'string') {
            return [error.message];
        }
        if (error.body) {
            if (typeof error.body.message === 'string') {
                return [error.body.message];
            }
            if (Array.isArray(error.body)) {
                return error.body.reduce(
                    (acc, e) => acc.concat(this._reduceErrors(e)),
                    []
                );
            }
            if (typeof error.body === 'string') {
                return [error.body];
            }
        }
        if (typeof error.statusText === 'string') {
            return [error.statusText];
        }
        return [JSON.stringify(error)];
    }

    getErrorMessage(error) {
        if (error.body) {
            if (error.body.message) {
                return error.body.message;
            }
            if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                return error.body.pageErrors[0].message;
            }
            if (error.body.fieldErrors) {
                const fieldErrors = Object.values(error.body.fieldErrors).flat();
                if (fieldErrors.length > 0) {
                    return fieldErrors[0].message;
                }
            }
        }
        return error.message || 'An unknown error occurred';
    }

    // -----------------------------
    // TOAST NOTIFICATIONS
    // -----------------------------
    showSuccess(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'success',
            mode: 'dismissable'
        }));
    }

    showError(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'error',
            mode: 'sticky'
        }));
    }

    showInfo(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'info',
            mode: 'dismissable'
        }));
    }
}
