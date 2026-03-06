/**
 * Mock data for testing loanMomentumPrint component
 * This data simulates the response from LoanMomentumRuntimeController.getLoanMomentumData
 *
 * To use: Set devMode="true" on the component or access without recordId
 * To disable: Comment out the import in loanMomentumPrint.js for production
 */
const MOCK_DATA = {
    productPackage: {
        isVisible: true,
        fields: [
            { apiName: 'Name', label: 'Name', displayLabel: 'Name', value: 'PP-2024-TEST-001' },
            {
                apiName: 'cm_product_package_type__c',
                label: 'Product Package Type',
                displayLabel: 'Product Package Type',
                value: 'New Facility'
            },
            {
                apiName: 'cm_main_account_number_crosscheck__c',
                label: 'Main Account Number',
                displayLabel: 'Main Account Number',
                value: 'NL91ABNA0417164300'
            },
            {
                apiName: 'cm_applicable_terms_conditions__c',
                label: 'Applicable Terms & Conditions',
                displayLabel: 'Applicable Terms & Conditions',
                value: 'ABN AMRO General Banking Conditions 2024'
            },
            {
                apiName: 'LLC_BI__Account__r.cm_lead_strategic_advisor_1__c',
                label: 'Lead Strategic Advisor',
                displayLabel: 'Lead Strategic Advisor',
                value: 'John van der Berg'
            },
            { apiName: 'llc_bi__status__c', label: 'Status', displayLabel: 'Status', value: 'In Progress' },
            {
                apiName: 'llc_bi__approval_status__c',
                label: 'Approval Status',
                displayLabel: 'Approval Status',
                value: 'Pending Approval'
            },
            {
                apiName: 'cm_Approver_2__r.name',
                label: 'First Approver',
                displayLabel: 'First Approver',
                value: 'Maria de Groot'
            },
            {
                apiName: 'cm_Final_Approver__r.name',
                label: 'Final Approver',
                displayLabel: 'Final Approver',
                value: 'Peter Jansen'
            },
            {
                apiName: 'cm_required_decision_date__c',
                label: 'Required Decision Date',
                displayLabel: 'Required Decision Date',
                value: '2024-03-15'
            },
            {
                apiName: 'LLC_BI__Account__r.llc_bi__next_review_date__c',
                label: 'Existing Review Date',
                displayLabel: 'Existing Review Date',
                value: '2024-06-30'
            },
            {
                apiName: 'cm_proposed_next_review_date__c',
                label: 'Proposed Next Review Date',
                displayLabel: 'Proposed Next Review Date',
                value: '2025-06-30'
            },
            { apiName: 'cm_client_unit__c', label: 'Client Unit', displayLabel: 'Client Unit', value: 'Corporate Banking NL' },
            {
                apiName: 'cm_credit_responsible_team__c',
                label: 'Credit Responsible Team',
                displayLabel: 'Credit Responsible Team',
                value: 'Credit Risk Management'
            },
            {
                apiName: 'LLC_BI__Account__r.cm_sbi_industry_1__c',
                label: 'Industry',
                displayLabel: 'Industry',
                value: 'Manufacturing - Industrial Equipment'
            },
            {
                apiName: 'cm_reason_proposal__c',
                label: 'Reason Proposal',
                displayLabel: 'Reason Proposal',
                value: 'Extension of existing credit facility with increased limit'
            }
        ],
        sections: [
            {
                id: 'pp-section-1764769788808-1',
                label: 'Leveraged Transaction',
                sectionType: 'fields',
                isVisible: true,
                fields: [
                    {
                        apiName: 'cm_leveraged_transaction_type__c',
                        label: 'Leveraged Transaction Type',
                        displayLabel: 'Leveraged Transaction Type',
                        value: 'LBO'
                    },
                    {
                        apiName: 'cm_leveraged_transaction_purpose__c',
                        label: 'Leveraged Transaction Purpose',
                        displayLabel: 'Leveraged Transaction Purpose',
                        value: 'Acquisition Financing'
                    },
                    {
                        apiName: 'cm_lead_sponsor__c',
                        label: 'Lead Sponsor',
                        displayLabel: 'Lead Sponsor',
                        value: 'ABC Private Equity Partners'
                    },
                    {
                        apiName: 'cm_additional_sponsors__c',
                        label: 'Additional Sponsors',
                        displayLabel: 'Additional Sponsors',
                        value: 'XYZ Capital Partners'
                    },
                    {
                        apiName: 'cm_ecb_gross_leverage__c',
                        label: 'ECB Gross Leverage',
                        displayLabel: 'ECB Gross Leverage',
                        value: '5.2x'
                    },
                    {
                        apiName: 'cm_majority_sponsor_owned__c',
                        label: 'Majority Sponsor Owned',
                        displayLabel: 'Majority Sponsor Owned',
                        value: 'Yes'
                    },
                    {
                        apiName: 'cm_covenant_structure__c',
                        label: 'Covenant Structure',
                        displayLabel: 'Covenant Structure',
                        value: 'Covenant-Lite'
                    },
                    {
                        apiName: 'cm_net_total_leverage_ratio__c',
                        label: 'Net Total Leverage Ratio',
                        displayLabel: 'Net Total Leverage Ratio',
                        value: '4.8x'
                    },
                    {
                        apiName: 'cm_net_senior_leverage_ratio__c',
                        label: 'Net Senior Leverage Ratio',
                        displayLabel: 'Net Senior Leverage Ratio',
                        value: '3.5x'
                    }
                ]
            },
            {
                id: 'pp-section-1767993284759',
                label: 'Overall Obligor Exposure',
                sectionType: 'related',
                isVisible: true,
                relatedRecords: [
                    {
                        id: 'ooe-rec-1',
                        fields: [
                            {
                                apiName: 'LLC_BI__Account__r.name',
                                label: 'Relationship Name',
                                displayLabel: 'Relationship Name Test',
                                value: 'Acme Industrial Holdings B.V.'
                            },
                            {
                                apiName: 'LLC_BI__Account__r.currencyisocode',
                                label: 'Currency',
                                displayLabel: 'Currency',
                                value: 'EUR'
                            },
                            {
                                apiName: 'LLC_BI__Account__r.llc_bi__total_direct_exposure__c',
                                label: 'OOE Existing',
                                displayLabel: 'OOE Existing',
                                value: '25,000,000.00'
                            },
                            {
                                apiName: 'LLC_BI__Account__r.cm_proposed_existing_direct_exposure__c',
                                label: 'Proposed + Existing Direct Exposure',
                                displayLabel: 'Proposed + Existing Direct Exposure',
                                value: '35,000,000.00'
                            }
                        ]
                    },
                    {
                        id: 'ooe-rec-2',
                        fields: [
                            {
                                apiName: 'LLC_BI__Account__r.name',
                                label: 'Relationship Name',
                                displayLabel: 'Relationship Name Test',
                                value: 'Acme Manufacturing B.V.'
                            },
                            {
                                apiName: 'LLC_BI__Account__r.currencyisocode',
                                label: 'Currency',
                                displayLabel: 'Currency',
                                value: 'EUR'
                            },
                            {
                                apiName: 'LLC_BI__Account__r.llc_bi__total_direct_exposure__c',
                                label: 'OOE Existing',
                                displayLabel: 'OOE Existing',
                                value: '15,000,000.00'
                            },
                            {
                                apiName: 'LLC_BI__Account__r.cm_proposed_existing_direct_exposure__c',
                                label: 'Proposed + Existing Direct Exposure',
                                displayLabel: 'Proposed + Existing Direct Exposure',
                                value: '20,000,000.00'
                            }
                        ]
                    }
                ]
            },
            {
                id: 'pp-section-1764771625812',
                label: 'Rating Overview',
                sectionType: 'related',
                isVisible: true,
                relatedRecords: [
                    {
                        id: 'rating-rec-1',
                        fields: [
                            { apiName: 'cm_ucr_existing__c', label: 'UCR Existing', displayLabel: 'UCR Existing', value: 'B+' },
                            { apiName: 'cm_ucr_selected__c', label: 'UCR Selected', displayLabel: 'UCR Selected', value: 'BB-' },
                            { apiName: 'cm_ucr_proposed__c', label: 'UCR Proposed', displayLabel: 'UCR Proposed', value: 'BB' },
                            {
                                apiName: 'cm_ucr_selected_for_review__c',
                                label: 'UCR Selected for Review',
                                displayLabel: 'UCR Selected for Review',
                                value: 'BB'
                            }
                        ]
                    },
                    {
                        id: 'rating-rec-2',
                        fields: [
                            { apiName: 'cm_ucr_existing__c', label: 'UCR Existing', displayLabel: 'UCR Existing', value: 'BB' },
                            { apiName: 'cm_ucr_selected__c', label: 'UCR Selected', displayLabel: 'UCR Selected', value: 'BB+' },
                            { apiName: 'cm_ucr_proposed__c', label: 'UCR Proposed', displayLabel: 'UCR Proposed', value: 'BBB-' },
                            {
                                apiName: 'cm_ucr_selected_for_review__c',
                                label: 'UCR Selected for Review',
                                displayLabel: 'UCR Selected for Review',
                                value: 'BBB-'
                            }
                        ]
                    }
                ]
            },
            {
                id: 'pp-section-1767994104889',
                label: 'Risk Classification',
                sectionType: 'fields',
                isVisible: true,
                fields: [
                    {
                        apiName: 'cm_watch_status_pp__c',
                        label: 'Proposed: Watch Status',
                        displayLabel: 'Proposed: Watch Status',
                        value: 'Normal'
                    },
                    {
                        apiName: 'LLC_BI__Account__r.cm_watch_status__c',
                        label: 'Existing: Watch Status',
                        displayLabel: 'Existing: Watch Status',
                        value: 'Watch List'
                    },
                    {
                        apiName: 'cm_performing_status_pp__c',
                        label: 'Proposed: Performing Status',
                        displayLabel: 'Proposed: Performing Status',
                        value: 'Performing'
                    },
                    {
                        apiName: 'LLC_BI__Account__r.cm_performing_status__c',
                        label: 'Existing: Performing Status',
                        displayLabel: 'Existing: Performing Status',
                        value: 'Performing'
                    },
                    {
                        apiName: 'cm_default_status_pp__c',
                        label: 'Proposed: Default Status',
                        displayLabel: 'Proposed: Default Status',
                        value: 'No Default'
                    },
                    {
                        apiName: 'LLC_BI__Account__r.cm_default_status__c',
                        label: 'Existing: Default Status',
                        displayLabel: 'Existing: Default Status',
                        value: 'No Default'
                    }
                ]
            }
        ]
    },
    loanPairs: [
        {
            proposedLoanId: 'a0B5g00000TEST01',
            proposedLoanName: 'Term Loan Facility A',
            existingLoanId: 'a0B5g00000TEST02',
            existingLoanName: 'Term Loan Facility A (Existing)',
            isVisible: true,
            fields: [
                { apiName: 'cm_gfid__c', label: 'GFID', displayLabel: 'GFID', proposedValue: 'GFID-2024-001', existingValue: 'GFID-2023-001' },
                {
                    apiName: 'llc_bi__lookupkey__c',
                    label: 'Lookup Key',
                    displayLabel: 'Lookup Key',
                    proposedValue: 'TL-2024-A',
                    existingValue: 'TL-2023-A'
                },
                {
                    apiName: 'full_product_name__c',
                    label: 'Type of Facility',
                    displayLabel: 'Type of Facility',
                    proposedValue: 'Term Loan - Senior Secured',
                    existingValue: 'Term Loan - Senior Secured'
                },
                {
                    apiName: 'cm_structure_category__c',
                    label: 'Facility Structure',
                    displayLabel: 'Facility Structure',
                    proposedValue: 'Bilateral',
                    existingValue: 'Bilateral'
                },
                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', proposedValue: 'EUR', existingValue: 'EUR' },
                {
                    apiName: 'llc_bi__amount__c',
                    label: 'Limit Amount',
                    displayLabel: 'Limit Amount',
                    proposedValue: '15,000,000.00',
                    existingValue: '10,000,000.00'
                },
                {
                    apiName: 'llc_bi__principal_balance__c',
                    label: 'Principal Balance',
                    displayLabel: 'Principal Balance',
                    proposedValue: '15,000,000.00',
                    existingValue: '8,500,000.00'
                },
                {
                    apiName: 'cm_original_loan_amount__c',
                    label: 'Original Loan Amount',
                    displayLabel: 'Original Loan Amount',
                    proposedValue: '15,000,000.00',
                    existingValue: '10,000,000.00'
                },
                {
                    apiName: 'cm_applicablelawcountry__c',
                    label: 'Applicable Law Country',
                    displayLabel: 'Applicable Law Country',
                    proposedValue: 'Netherlands',
                    existingValue: 'Netherlands'
                },
                {
                    apiName: 'cm_commitment_type__c',
                    label: 'Commitment Type',
                    displayLabel: 'Commitment Type',
                    proposedValue: 'Committed',
                    existingValue: 'Committed'
                },
                {
                    apiName: 'cm_FI_CODE__r.name',
                    label: 'FI Code',
                    displayLabel: 'FI Code',
                    proposedValue: 'FI-001-NL',
                    existingValue: 'FI-001-NL'
                },
                {
                    apiName: 'cm_eligible_for_infrastructure__c',
                    label: 'Eligible for Infrastructure Support',
                    displayLabel: 'Eligible for Infrastructure Support',
                    proposedValue: 'Yes',
                    existingValue: 'No'
                },
                {
                    apiName: 'cm_sustainability_acceleration_type__c',
                    label: 'Sustainability Acceleration Type',
                    displayLabel: 'Sustainability Acceleration Type',
                    proposedValue: 'Green Loan',
                    existingValue: ''
                }
            ],
            loanSections: [
                {
                    id: 'loan-section-1764612152715-2',
                    label: 'Key Dates',
                    isVisible: true,
                    fields: [
                        {
                            apiName: 'cm_withdrawal_date__c',
                            label: 'Withdrawal Date',
                            displayLabel: 'Withdrawal Date',
                            proposedValue: '2024-04-01',
                            existingValue: '2023-01-15'
                        },
                        {
                            apiName: 'cm_ultimate_draw_date__c',
                            label: 'Ultimate Draw Date',
                            displayLabel: 'Ultimate Draw Date',
                            proposedValue: '2024-06-30',
                            existingValue: '2023-03-31'
                        },
                        {
                            apiName: 'llc_bi__maturity_date__c',
                            label: 'Maturity Date',
                            displayLabel: 'Maturity Date',
                            proposedValue: '2029-04-01',
                            existingValue: '2028-01-15'
                        },
                        {
                            apiName: 'cm_until_further_notice__c',
                            label: 'Until Further Notice',
                            displayLabel: 'Until Further Notice',
                            proposedValue: 'No',
                            existingValue: 'No'
                        }
                    ]
                },
                {
                    id: 'loan-section-1767995516715',
                    label: 'Relationship & Account Numbers',
                    isVisible: true,
                    fields: [
                        {
                            apiName: 'cm_Disbursement_Relationship__r.name',
                            label: 'Disbursement Account',
                            displayLabel: 'Disbursement Account',
                            proposedValue: 'Acme Industrial Holdings B.V.',
                            existingValue: 'Acme Industrial Holdings B.V.'
                        },
                        {
                            apiName: 'cm_disbursement_account_number__c',
                            label: 'Disbursement Account Number',
                            displayLabel: 'Disbursement Account Number',
                            proposedValue: 'NL91ABNA0417164300',
                            existingValue: 'NL91ABNA0417164300'
                        },
                        {
                            apiName: 'cm_Interest_Relationship__r.name',
                            label: 'Interest Account',
                            displayLabel: 'Interest Account',
                            proposedValue: 'Acme Industrial Holdings B.V.',
                            existingValue: 'Acme Industrial Holdings B.V.'
                        },
                        {
                            apiName: 'cm_Repayment_Relationship__r.name',
                            label: 'Repayment Account',
                            displayLabel: 'Repayment Account',
                            proposedValue: 'Acme Industrial Holdings B.V.',
                            existingValue: 'Acme Industrial Holdings B.V.'
                        }
                    ]
                },
                {
                    id: 'loan-section-1767995246214',
                    label: 'Pricing Details & Product Specifics',
                    isVisible: true,
                    fields: [
                        {
                            apiName: 'llc_bi__term_months__c',
                            label: 'Tenor (Term Months)',
                            displayLabel: 'Tenor (Term Months)',
                            proposedValue: '60',
                            existingValue: '60'
                        },
                        { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', proposedValue: 'EUR', existingValue: 'EUR' },
                        {
                            apiName: 'llc_bi__principal_balance__c',
                            label: 'Principal Balance',
                            displayLabel: 'Principal Balance',
                            proposedValue: '15,000,000.00',
                            existingValue: '8,500,000.00'
                        },
                        {
                            apiName: 'cm_repayment_profile_type__c',
                            label: 'Repayment Profile Type',
                            displayLabel: 'Repayment Profile Type',
                            proposedValue: 'Quarterly Amortization',
                            existingValue: 'Quarterly Amortization'
                        },
                        {
                            apiName: 'llc_bi__first_payment_date__c',
                            label: 'First Repayment Date',
                            displayLabel: 'First Repayment Date',
                            proposedValue: '2024-07-01',
                            existingValue: '2023-04-15'
                        }
                    ]
                }
            ],
            level1Sections: [
                {
                    id: 'lvl1-10',
                    label: 'Reduction Scheme',
                    isVisible: true,
                    proposedRecords: [
                        {
                            id: 'rs-prop-1',
                            fields: [
                                { apiName: 'cm_type__c', label: 'Type', displayLabel: 'Type', value: 'Scheduled Reduction' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'Quarterly' },
                                {
                                    apiName: 'cm_number_of_reductions__c',
                                    label: 'Number of Reductions',
                                    displayLabel: 'Number of Reductions',
                                    value: '20'
                                },
                                { apiName: 'cm_amount__c', label: 'Amount', displayLabel: 'Amount', value: '750,000.00' },
                                { apiName: 'cm_start_date__c', label: 'Start Date', displayLabel: 'Start Date', value: '2024-07-01' },
                                { apiName: 'cm_end_date__c', label: 'End Date', displayLabel: 'End Date', value: '2029-04-01' }
                            ]
                        },
                        {
                            id: 'rs-prop-2',
                            fields: [
                                { apiName: 'cm_type__c', label: 'Type', displayLabel: 'Type', value: 'Bullet Repayment' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'At Maturity' },
                                {
                                    apiName: 'cm_number_of_reductions__c',
                                    label: 'Number of Reductions',
                                    displayLabel: 'Number of Reductions',
                                    value: '1'
                                },
                                { apiName: 'cm_amount__c', label: 'Amount', displayLabel: 'Amount', value: '5,000,000.00' },
                                { apiName: 'cm_start_date__c', label: 'Start Date', displayLabel: 'Start Date', value: '2029-04-01' },
                                { apiName: 'cm_end_date__c', label: 'End Date', displayLabel: 'End Date', value: '2029-04-01' }
                            ]
                        }
                    ],
                    existingRecords: [
                        {
                            id: 'rs-exist-1',
                            fields: [
                                { apiName: 'cm_type__c', label: 'Type', displayLabel: 'Type', value: 'Scheduled Reduction' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'Quarterly' },
                                {
                                    apiName: 'cm_number_of_reductions__c',
                                    label: 'Number of Reductions',
                                    displayLabel: 'Number of Reductions',
                                    value: '20'
                                },
                                { apiName: 'cm_amount__c', label: 'Amount', displayLabel: 'Amount', value: '500,000.00' },
                                { apiName: 'cm_start_date__c', label: 'Start Date', displayLabel: 'Start Date', value: '2023-04-15' },
                                { apiName: 'cm_end_date__c', label: 'End Date', displayLabel: 'End Date', value: '2028-01-15' }
                            ]
                        },
                        {
                            id: 'rs-exist-2',
                            fields: [
                                { apiName: 'cm_type__c', label: 'Type', displayLabel: 'Type', value: 'Bullet Repayment' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'At Maturity' },
                                {
                                    apiName: 'cm_number_of_reductions__c',
                                    label: 'Number of Reductions',
                                    displayLabel: 'Number of Reductions',
                                    value: '1'
                                },
                                { apiName: 'cm_amount__c', label: 'Amount', displayLabel: 'Amount', value: '2,000,000.00' },
                                { apiName: 'cm_start_date__c', label: 'Start Date', displayLabel: 'Start Date', value: '2028-01-15' },
                                { apiName: 'cm_end_date__c', label: 'End Date', displayLabel: 'End Date', value: '2028-01-15' }
                            ]
                        }
                    ]
                },
                {
                    id: 'lvl1-2',
                    label: 'Borrowing Structure',
                    isVisible: true,
                    proposedRecords: [
                        {
                            id: 'bs-prop-1',
                            fields: [
                                {
                                    apiName: 'LLC_BI__Account__r.name',
                                    label: 'Borrower Name',
                                    displayLabel: 'Borrower Name',
                                    value: 'Acme Industrial Holdings B.V.'
                                },
                                { apiName: 'llc_bi__ownership__c', label: 'Ownership', displayLabel: 'Ownership', value: '100%' },
                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Primary Borrower' },
                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-001-NL' }
                            ]
                        },
                        {
                            id: 'bs-prop-2',
                            fields: [
                                {
                                    apiName: 'LLC_BI__Account__r.name',
                                    label: 'Borrower Name',
                                    displayLabel: 'Borrower Name',
                                    value: 'Acme Manufacturing B.V.'
                                },
                                { apiName: 'llc_bi__ownership__c', label: 'Ownership', displayLabel: 'Ownership', value: '0%' },
                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Guarantor' },
                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-002-NL' }
                            ]
                        }
                    ],
                    existingRecords: [
                        {
                            id: 'bs-exist-1',
                            fields: [
                                {
                                    apiName: 'LLC_BI__Account__r.name',
                                    label: 'Borrower Name',
                                    displayLabel: 'Borrower Name',
                                    value: 'Acme Industrial Holdings B.V.'
                                },
                                { apiName: 'llc_bi__ownership__c', label: 'Ownership', displayLabel: 'Ownership', value: '100%' },
                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Primary Borrower' },
                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-001-NL' }
                            ]
                        },
                        {
                            id: 'bs-exist-2',
                            fields: [
                                {
                                    apiName: 'LLC_BI__Account__r.name',
                                    label: 'Borrower Name',
                                    displayLabel: 'Borrower Name',
                                    value: 'Acme Manufacturing B.V.'
                                },
                                { apiName: 'llc_bi__ownership__c', label: 'Ownership', displayLabel: 'Ownership', value: '0%' },
                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Guarantor' },
                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-002-NL' }
                            ]
                        }
                    ]
                },
                {
                    id: 'lvl1-3',
                    label: 'Fees & Commission',
                    isVisible: true,
                    proposedRecords: [
                        {
                            id: 'fee-prop-1',
                            fields: [
                                { apiName: 'llc_bi__fee_type__c', label: 'Fee Type', displayLabel: 'Fee Type', value: 'Arrangement Fee' },
                                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                { apiName: 'llc_bi__amount__c', label: 'Fee Amount', displayLabel: 'Fee Amount', value: '75,000.00' },
                                { apiName: 'llc_bi__percentage__c', label: 'Fee Percentage', displayLabel: 'Fee Percentage', value: '0.50%' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'One-time' }
                            ]
                        },
                        {
                            id: 'fee-prop-2',
                            fields: [
                                { apiName: 'llc_bi__fee_type__c', label: 'Fee Type', displayLabel: 'Fee Type', value: 'Commitment Fee' },
                                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                { apiName: 'llc_bi__amount__c', label: 'Fee Amount', displayLabel: 'Fee Amount', value: '' },
                                { apiName: 'llc_bi__percentage__c', label: 'Fee Percentage', displayLabel: 'Fee Percentage', value: '0.25%' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'Quarterly' }
                            ]
                        }
                    ],
                    existingRecords: [
                        {
                            id: 'fee-exist-1',
                            fields: [
                                { apiName: 'llc_bi__fee_type__c', label: 'Fee Type', displayLabel: 'Fee Type', value: 'Arrangement Fee' },
                                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                { apiName: 'llc_bi__amount__c', label: 'Fee Amount', displayLabel: 'Fee Amount', value: '50,000.00' },
                                { apiName: 'llc_bi__percentage__c', label: 'Fee Percentage', displayLabel: 'Fee Percentage', value: '0.50%' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'One-time' }
                            ]
                        },
                        {
                            id: 'fee-exist-2',
                            fields: [
                                { apiName: 'llc_bi__fee_type__c', label: 'Fee Type', displayLabel: 'Fee Type', value: 'Commitment Fee' },
                                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                { apiName: 'llc_bi__amount__c', label: 'Fee Amount', displayLabel: 'Fee Amount', value: '' },
                                { apiName: 'llc_bi__percentage__c', label: 'Fee Percentage', displayLabel: 'Fee Percentage', value: '0.20%' },
                                { apiName: 'cm_frequency__c', label: 'Frequency', displayLabel: 'Frequency', value: 'Quarterly' }
                            ]
                        }
                    ]
                }
            ],
            level3Sections: [
                {
                    id: 'lvl3-1',
                    label: 'Repayment Stream',
                    isVisible: true,
                    proposedRecords: [
                        {
                            id: 'rs-prop-1',
                            fields: [
                                { apiName: 'llc_bi__sequence__c', label: 'Sequence', displayLabel: 'Sequence', value: '1' },
                                { apiName: 'llc_bi__term_length__c', label: 'Term Length', displayLabel: 'Term Length', value: '60' }
                            ],
                            nestedChildren: [
                                {
                                    id: 'rpc-prop-1-1',
                                    fields: [
                                        {
                                            apiName: 'llc_bi__payment_type__c',
                                            label: 'Payment Type',
                                            displayLabel: 'Payment Type',
                                            value: 'Principal + Interest'
                                        },
                                        {
                                            apiName: 'llc_bi__interest_payment_frequency__c',
                                            label: 'Interest Payment Frequency',
                                            displayLabel: 'Interest Payment Frequency',
                                            value: 'Quarterly'
                                        },
                                        {
                                            apiName: 'cm_first_interest_payment_date__c',
                                            label: 'First Interest Payment Date',
                                            displayLabel: 'First Interest Payment Date',
                                            value: '2024-07-01'
                                        },
                                        { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                        { apiName: 'llc_bi__amount__c', label: 'Amount', displayLabel: 'Amount', value: '750,000.00' }
                                    ]
                                },
                                {
                                    id: 'rpc-prop-1-2',
                                    fields: [
                                        { apiName: 'llc_bi__payment_type__c', label: 'Payment Type', displayLabel: 'Payment Type', value: 'Bullet' },
                                        {
                                            apiName: 'llc_bi__interest_payment_frequency__c',
                                            label: 'Interest Payment Frequency',
                                            displayLabel: 'Interest Payment Frequency',
                                            value: 'At Maturity'
                                        },
                                        {
                                            apiName: 'cm_first_interest_payment_date__c',
                                            label: 'First Interest Payment Date',
                                            displayLabel: 'First Interest Payment Date',
                                            value: '2029-04-01'
                                        },
                                        { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                        { apiName: 'llc_bi__amount__c', label: 'Amount', displayLabel: 'Amount', value: '5,000,000.00' }
                                    ]
                                }
                            ]
                        },
                        {
                            id: 'rs-prop-2',
                            fields: [
                                { apiName: 'llc_bi__sequence__c', label: 'Sequence', displayLabel: 'Sequence', value: '2' },
                                { apiName: 'llc_bi__term_length__c', label: 'Term Length', displayLabel: 'Term Length', value: '24' }
                            ],
                            nestedChildren: [
                                {
                                    id: 'rpc-prop-2-1',
                                    fields: [
                                        {
                                            apiName: 'llc_bi__payment_type__c',
                                            label: 'Payment Type',
                                            displayLabel: 'Payment Type',
                                            value: 'Interest Only'
                                        },
                                        {
                                            apiName: 'llc_bi__interest_payment_frequency__c',
                                            label: 'Interest Payment Frequency',
                                            displayLabel: 'Interest Payment Frequency',
                                            value: 'Monthly'
                                        },
                                        {
                                            apiName: 'cm_first_interest_payment_date__c',
                                            label: 'First Interest Payment Date',
                                            displayLabel: 'First Interest Payment Date',
                                            value: '2024-05-01'
                                        },
                                        { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                        { apiName: 'llc_bi__amount__c', label: 'Amount', displayLabel: 'Amount', value: '' }
                                    ]
                                }
                            ]
                        }
                    ],
                    existingRecords: [
                        {
                            id: 'rs-exist-1',
                            fields: [
                                { apiName: 'llc_bi__sequence__c', label: 'Sequence', displayLabel: 'Sequence', value: '1' },
                                { apiName: 'llc_bi__term_length__c', label: 'Term Length', displayLabel: 'Term Length', value: '60' }
                            ],
                            nestedChildren: [
                                {
                                    id: 'rpc-exist-1-1',
                                    fields: [
                                        {
                                            apiName: 'llc_bi__payment_type__c',
                                            label: 'Payment Type',
                                            displayLabel: 'Payment Type',
                                            value: 'Principal + Interest'
                                        },
                                        {
                                            apiName: 'llc_bi__interest_payment_frequency__c',
                                            label: 'Interest Payment Frequency',
                                            displayLabel: 'Interest Payment Frequency',
                                            value: 'Quarterly'
                                        },
                                        {
                                            apiName: 'cm_first_interest_payment_date__c',
                                            label: 'First Interest Payment Date',
                                            displayLabel: 'First Interest Payment Date',
                                            value: '2023-04-15'
                                        },
                                        { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                        { apiName: 'llc_bi__amount__c', label: 'Amount', displayLabel: 'Amount', value: '500,000.00' }
                                    ]
                                },
                                {
                                    id: 'rpc-exist-1-2',
                                    fields: [
                                        { apiName: 'llc_bi__payment_type__c', label: 'Payment Type', displayLabel: 'Payment Type', value: 'Bullet' },
                                        {
                                            apiName: 'llc_bi__interest_payment_frequency__c',
                                            label: 'Interest Payment Frequency',
                                            displayLabel: 'Interest Payment Frequency',
                                            value: 'At Maturity'
                                        },
                                        {
                                            apiName: 'cm_first_interest_payment_date__c',
                                            label: 'First Interest Payment Date',
                                            displayLabel: 'First Interest Payment Date',
                                            value: '2028-01-15'
                                        },
                                        { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                        { apiName: 'llc_bi__amount__c', label: 'Amount', displayLabel: 'Amount', value: '2,000,000.00' }
                                    ]
                                }
                            ]
                        }
                    ]
                },
                {
                    id: 'lvl3-2',
                    label: 'Rate Stream',
                    isVisible: true,
                    proposedRecords: [
                        {
                            id: 'rate-prop-1',
                            fields: [{ apiName: 'llc_bi__term_length__c', label: 'Term Length', displayLabel: 'Term Length', value: '60' }],
                            nestedChildren: [
                                {
                                    id: 'rate-comp-prop-1-1',
                                    fields: [
                                        {
                                            apiName: 'llc_bi__interest_rate_type__c',
                                            label: 'Interest Rate Type',
                                            displayLabel: 'Interest Rate Type',
                                            value: 'Floating'
                                        },
                                        {
                                            apiName: 'llc_bi__all_in_rate__c',
                                            label: 'All-In Rate',
                                            displayLabel: 'All-In Rate',
                                            value: '5.75%'
                                        },
                                        { apiName: 'llc_bi__index__c', label: 'Index', displayLabel: 'Index', value: 'EURIBOR 3M' },
                                        {
                                            apiName: 'llc_bi__spread__c',
                                            label: 'Margin / Spread (%)',
                                            displayLabel: 'Margin / Spread (%)',
                                            value: '2.50%'
                                        }
                                    ]
                                },
                                {
                                    id: 'rate-comp-prop-1-2',
                                    fields: [
                                        {
                                            apiName: 'llc_bi__interest_rate_type__c',
                                            label: 'Interest Rate Type',
                                            displayLabel: 'Interest Rate Type',
                                            value: 'Floor'
                                        },
                                        {
                                            apiName: 'llc_bi__all_in_rate__c',
                                            label: 'All-In Rate',
                                            displayLabel: 'All-In Rate',
                                            value: '0.00%'
                                        },
                                        { apiName: 'llc_bi__index__c', label: 'Index', displayLabel: 'Index', value: '' },
                                        { apiName: 'llc_bi__spread__c', label: 'Margin / Spread (%)', displayLabel: 'Margin / Spread (%)', value: '' }
                                    ]
                                }
                            ]
                        }
                    ],
                    existingRecords: [
                        {
                            id: 'rate-exist-1',
                            fields: [{ apiName: 'llc_bi__term_length__c', label: 'Term Length', displayLabel: 'Term Length', value: '60' }],
                            nestedChildren: [
                                {
                                    id: 'rate-comp-exist-1-1',
                                    fields: [
                                        {
                                            apiName: 'llc_bi__interest_rate_type__c',
                                            label: 'Interest Rate Type',
                                            displayLabel: 'Interest Rate Type',
                                            value: 'Floating'
                                        },
                                        {
                                            apiName: 'llc_bi__all_in_rate__c',
                                            label: 'All-In Rate',
                                            displayLabel: 'All-In Rate',
                                            value: '5.25%'
                                        },
                                        { apiName: 'llc_bi__index__c', label: 'Index', displayLabel: 'Index', value: 'EURIBOR 3M' },
                                        {
                                            apiName: 'llc_bi__spread__c',
                                            label: 'Margin / Spread (%)',
                                            displayLabel: 'Margin / Spread (%)',
                                            value: '2.25%'
                                        }
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ],
            level4Sections: [
                {
                    id: 'lvl4-1',
                    label: 'Security Right - Light',
                    isVisible: true,
                    proposedRecords: [
                        {
                            id: 'pledge-prop-1',
                            fields: [],
                            collateral: {
                                id: 'coll-prop-1',
                                fields: [
                                    { apiName: 'name', label: 'Name', displayLabel: 'Name', value: 'SR-2024-001' },
                                    {
                                        apiName: 'LLC_BI__Collateral_Type__r.name',
                                        label: 'Collateral Type',
                                        displayLabel: 'Collateral Type',
                                        value: 'Security Right Lite'
                                    },
                                    { apiName: 'llc_bi__status__c', label: 'Status', displayLabel: 'Status', value: 'Active' },
                                    { apiName: 'cm_sr_gcid_sequence__c', label: 'GCID', displayLabel: 'GCID', value: 'GCID-001' },
                                    { apiName: 'cm_sr_rank__c', label: 'Rank', displayLabel: 'Rank', value: '1' },
                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                    {
                                        apiName: 'cm_collateral_value__c',
                                        label: 'Total Collateral Value',
                                        displayLabel: 'Total Collateral Value',
                                        value: '20,000,000.00'
                                    }
                                ],
                                ownersLabel: 'Owners',
                                owners: [
                                    {
                                        id: 'owner-prop-1-1',
                                        fields: [
                                            {
                                                apiName: 'LLC_BI__Account__r.name',
                                                label: 'Owner Name',
                                                displayLabel: 'Owner Name',
                                                value: 'Acme Industrial Holdings B.V.'
                                            },
                                            {
                                                apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                label: 'BCID',
                                                displayLabel: 'BCID',
                                                value: 'BC-001-NL'
                                            },
                                            {
                                                apiName: 'LLC_BI__Account__r.cm_counterparty_id__c',
                                                label: 'Counterparty ID',
                                                displayLabel: 'Counterparty ID',
                                                value: 'CP-001'
                                            },
                                            {
                                                apiName: 'llc_bi__primary_owner__c',
                                                label: 'Primary Owner',
                                                displayLabel: 'Primary Owner',
                                                value: 'Yes'
                                            }
                                        ]
                                    },
                                    {
                                        id: 'owner-prop-1-2',
                                        fields: [
                                            {
                                                apiName: 'LLC_BI__Account__r.name',
                                                label: 'Owner Name',
                                                displayLabel: 'Owner Name',
                                                value: 'Acme Manufacturing B.V.'
                                            },
                                            {
                                                apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                label: 'BCID',
                                                displayLabel: 'BCID',
                                                value: 'BC-002-NL'
                                            },
                                            {
                                                apiName: 'LLC_BI__Account__r.cm_counterparty_id__c',
                                                label: 'Counterparty ID',
                                                displayLabel: 'Counterparty ID',
                                                value: 'CP-002'
                                            },
                                            { apiName: 'llc_bi__primary_owner__c', label: 'Primary Owner', displayLabel: 'Primary Owner', value: 'No' }
                                        ]
                                    }
                                ],
                                groupsLabel: 'Assets',
                                groups: [
                                    {
                                        id: 'asset-prop-1-1',
                                        fields: [
                                            { apiName: 'name', label: 'Name', displayLabel: 'Name', value: 'Industrial Equipment Pool A' },
                                            {
                                                apiName: 'cm_collateral_type_formula__c',
                                                label: 'Collateral Type',
                                                displayLabel: 'Collateral Type',
                                                value: 'Equipment'
                                            },
                                            { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                            { apiName: 'llc_bi__value__c', label: 'Value', displayLabel: 'Value', value: '12,000,000.00' }
                                        ],
                                        childrenLabel: 'Valuations',
                                        children: [
                                            {
                                                id: 'val-prop-1-1-1',
                                                fields: [
                                                    { apiName: 'llc_bi__active__c', label: 'Active', displayLabel: 'Active', value: 'Yes' },
                                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                                    {
                                                        apiName: 'cm_nominal_value__c',
                                                        label: 'Nominal Value',
                                                        displayLabel: 'Nominal Value',
                                                        value: '12,500,000.00'
                                                    },
                                                    {
                                                        apiName: 'cm_appraisal_company_1__c',
                                                        label: 'Appraisal Company',
                                                        displayLabel: 'Appraisal Company',
                                                        value: 'Deloitte Valuation Services'
                                                    }
                                                ]
                                            },
                                            {
                                                id: 'val-prop-1-1-2',
                                                fields: [
                                                    { apiName: 'llc_bi__active__c', label: 'Active', displayLabel: 'Active', value: 'No' },
                                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                                    {
                                                        apiName: 'cm_nominal_value__c',
                                                        label: 'Nominal Value',
                                                        displayLabel: 'Nominal Value',
                                                        value: '11,800,000.00'
                                                    },
                                                    {
                                                        apiName: 'cm_appraisal_company_1__c',
                                                        label: 'Appraisal Company',
                                                        displayLabel: 'Appraisal Company',
                                                        value: 'KPMG Valuation'
                                                    }
                                                ]
                                            }
                                        ]
                                    },
                                    {
                                        id: 'asset-prop-1-2',
                                        fields: [
                                            { apiName: 'name', label: 'Name', displayLabel: 'Name', value: 'Real Estate - Warehouse Amsterdam' },
                                            {
                                                apiName: 'cm_collateral_type_formula__c',
                                                label: 'Collateral Type',
                                                displayLabel: 'Collateral Type',
                                                value: 'Real Estate'
                                            },
                                            { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                            { apiName: 'llc_bi__value__c', label: 'Value', displayLabel: 'Value', value: '8,000,000.00' }
                                        ],
                                        childrenLabel: 'Valuations',
                                        children: [
                                            {
                                                id: 'val-prop-1-2-1',
                                                fields: [
                                                    { apiName: 'llc_bi__active__c', label: 'Active', displayLabel: 'Active', value: 'Yes' },
                                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                                    {
                                                        apiName: 'cm_nominal_value__c',
                                                        label: 'Nominal Value',
                                                        displayLabel: 'Nominal Value',
                                                        value: '8,200,000.00'
                                                    },
                                                    {
                                                        apiName: 'cm_appraisal_company_1__c',
                                                        label: 'Appraisal Company',
                                                        displayLabel: 'Appraisal Company',
                                                        value: 'JLL Valuation'
                                                    }
                                                ]
                                            }
                                        ]
                                    }
                                ],
                                valuationsLabel: 'Valuations',
                                valuations: []
                            }
                        },
                        {
                            id: 'pledge-prop-2',
                            fields: [],
                            collateral: {
                                id: 'coll-prop-2',
                                fields: [
                                    { apiName: 'name', label: 'Name', displayLabel: 'Name', value: 'SR-2024-002' },
                                    {
                                        apiName: 'LLC_BI__Collateral_Type__r.name',
                                        label: 'Collateral Type',
                                        displayLabel: 'Collateral Type',
                                        value: 'Security Right Lite'
                                    },
                                    { apiName: 'llc_bi__status__c', label: 'Status', displayLabel: 'Status', value: 'Pending' },
                                    { apiName: 'cm_sr_gcid_sequence__c', label: 'GCID', displayLabel: 'GCID', value: 'GCID-002' },
                                    { apiName: 'cm_sr_rank__c', label: 'Rank', displayLabel: 'Rank', value: '2' },
                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                    {
                                        apiName: 'cm_collateral_value__c',
                                        label: 'Total Collateral Value',
                                        displayLabel: 'Total Collateral Value',
                                        value: '5,000,000.00'
                                    }
                                ],
                                ownersLabel: 'Owners',
                                owners: [
                                    {
                                        id: 'owner-prop-2-1',
                                        fields: [
                                            {
                                                apiName: 'LLC_BI__Account__r.name',
                                                label: 'Owner Name',
                                                displayLabel: 'Owner Name',
                                                value: 'Acme Logistics B.V.'
                                            },
                                            {
                                                apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                label: 'BCID',
                                                displayLabel: 'BCID',
                                                value: 'BC-003-NL'
                                            },
                                            {
                                                apiName: 'llc_bi__primary_owner__c',
                                                label: 'Primary Owner',
                                                displayLabel: 'Primary Owner',
                                                value: 'Yes'
                                            }
                                        ]
                                    }
                                ],
                                groupsLabel: 'Assets',
                                groups: [],
                                valuationsLabel: 'Valuations',
                                valuations: [
                                    {
                                        id: 'dirval-prop-2-1',
                                        fields: [
                                            { apiName: 'llc_bi__active__c', label: 'Active', displayLabel: 'Active', value: 'Yes' },
                                            { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                            {
                                                apiName: 'cm_nominal_value__c',
                                                label: 'Nominal Value',
                                                displayLabel: 'Nominal Value',
                                                value: '5,500,000.00'
                                            }
                                        ]
                                    }
                                ]
                            }
                        }
                    ],
                    existingRecords: [
                        {
                            id: 'pledge-exist-1',
                            fields: [],
                            collateral: {
                                id: 'coll-exist-1',
                                fields: [
                                    { apiName: 'name', label: 'Name', displayLabel: 'Name', value: 'SR-2023-001' },
                                    {
                                        apiName: 'LLC_BI__Collateral_Type__r.name',
                                        label: 'Collateral Type',
                                        displayLabel: 'Collateral Type',
                                        value: 'Security Right Lite'
                                    },
                                    { apiName: 'llc_bi__status__c', label: 'Status', displayLabel: 'Status', value: 'Active' },
                                    { apiName: 'cm_sr_gcid_sequence__c', label: 'GCID', displayLabel: 'GCID', value: 'GCID-001' },
                                    { apiName: 'cm_sr_rank__c', label: 'Rank', displayLabel: 'Rank', value: '1' },
                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                    {
                                        apiName: 'cm_collateral_value__c',
                                        label: 'Total Collateral Value',
                                        displayLabel: 'Total Collateral Value',
                                        value: '15,000,000.00'
                                    }
                                ],
                                ownersLabel: 'Owners',
                                owners: [
                                    {
                                        id: 'owner-exist-1-1',
                                        fields: [
                                            {
                                                apiName: 'LLC_BI__Account__r.name',
                                                label: 'Owner Name',
                                                displayLabel: 'Owner Name',
                                                value: 'Acme Industrial Holdings B.V.'
                                            },
                                            {
                                                apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                label: 'BCID',
                                                displayLabel: 'BCID',
                                                value: 'BC-001-NL'
                                            },
                                            {
                                                apiName: 'llc_bi__primary_owner__c',
                                                label: 'Primary Owner',
                                                displayLabel: 'Primary Owner',
                                                value: 'Yes'
                                            }
                                        ]
                                    }
                                ],
                                groupsLabel: 'Assets',
                                groups: [
                                    {
                                        id: 'asset-exist-1-1',
                                        fields: [
                                            { apiName: 'name', label: 'Name', displayLabel: 'Name', value: 'Industrial Equipment Pool A' },
                                            {
                                                apiName: 'cm_collateral_type_formula__c',
                                                label: 'Collateral Type',
                                                displayLabel: 'Collateral Type',
                                                value: 'Equipment'
                                            },
                                            { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                            { apiName: 'llc_bi__value__c', label: 'Value', displayLabel: 'Value', value: '10,000,000.00' }
                                        ],
                                        childrenLabel: 'Valuations',
                                        children: [
                                            {
                                                id: 'val-exist-1-1-1',
                                                fields: [
                                                    { apiName: 'llc_bi__active__c', label: 'Active', displayLabel: 'Active', value: 'Yes' },
                                                    { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', value: 'EUR' },
                                                    {
                                                        apiName: 'cm_nominal_value__c',
                                                        label: 'Nominal Value',
                                                        displayLabel: 'Nominal Value',
                                                        value: '10,500,000.00'
                                                    }
                                                ]
                                            }
                                        ]
                                    }
                                ],
                                valuationsLabel: 'Valuations',
                                valuations: []
                            }
                        }
                    ]
                }
            ],
            childLoansSections: [
                {
                    childType: 'Limit',
                    isVisible: true,
                    childLoanPairs: [
                        {
                            proposedLoanId: 'a0B5g00000LIMIT01',
                            proposedLoanName: 'Limit Facility 1',
                            existingLoanId: 'a0B5g00000LIMIT02',
                            existingLoanName: 'Limit Facility 1 (Existing)',
                            fields: [
                                {
                                    apiName: 'llc_bi__structure_hierarchy__c',
                                    label: 'Structure Hierarchy',
                                    displayLabel: 'Structure Hierarchy',
                                    proposedValue: 'Parent > Limit 1',
                                    existingValue: 'Parent > Limit 1'
                                },
                                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', proposedValue: 'EUR', existingValue: 'EUR' },
                                {
                                    apiName: 'llc_bi__amount__c',
                                    label: 'Limit Amount',
                                    displayLabel: 'Limit Amount',
                                    proposedValue: '10,000,000.00',
                                    existingValue: '8,000,000.00'
                                },
                                {
                                    apiName: 'llc_bi__maturity_date__c',
                                    label: 'Maturity Date',
                                    displayLabel: 'Maturity Date',
                                    proposedValue: '2029-04-01',
                                    existingValue: '2028-01-15'
                                }
                            ],
                            level1Sections: [
                                {
                                    id: 'cl-1-lvl1-1766950547485',
                                    label: 'Borrowers on Limit',
                                    isVisible: true,
                                    proposedRecords: [
                                        {
                                            id: 'cl-bs-prop-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Industrial Holdings B.V.'
                                                },
                                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-001-NL' },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        },
                                        {
                                            id: 'cl-bs-prop-2',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Manufacturing B.V.'
                                                },
                                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-002-NL' },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Co-Borrower' }
                                            ]
                                        }
                                    ],
                                    existingRecords: [
                                        {
                                            id: 'cl-bs-exist-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Industrial Holdings B.V.'
                                                },
                                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-001-NL' },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        }
                                    ]
                                }
                            ]
                        },
                        {
                            proposedLoanId: 'a0B5g00000LIMIT03',
                            proposedLoanName: 'Limit Facility 2',
                            existingLoanId: null,
                            existingLoanName: null,
                            fields: [
                                {
                                    apiName: 'llc_bi__structure_hierarchy__c',
                                    label: 'Structure Hierarchy',
                                    displayLabel: 'Structure Hierarchy',
                                    proposedValue: 'Parent > Limit 2',
                                    existingValue: ''
                                },
                                { apiName: 'currencyisocode', label: 'Currency', displayLabel: 'Currency', proposedValue: 'EUR', existingValue: '' },
                                {
                                    apiName: 'llc_bi__amount__c',
                                    label: 'Limit Amount',
                                    displayLabel: 'Limit Amount',
                                    proposedValue: '5,000,000.00',
                                    existingValue: ''
                                },
                                {
                                    apiName: 'llc_bi__maturity_date__c',
                                    label: 'Maturity Date',
                                    displayLabel: 'Maturity Date',
                                    proposedValue: '2027-12-31',
                                    existingValue: ''
                                }
                            ],
                            level1Sections: [
                                {
                                    id: 'cl-2-lvl1-1766950547486',
                                    label: 'Borrowers on Limit',
                                    isVisible: true,
                                    proposedRecords: [
                                        {
                                            id: 'cl2-bs-prop-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Logistics B.V.'
                                                },
                                                { apiName: 'cm_bc_id_formula__c', label: 'BC ID', displayLabel: 'BC ID', value: 'BC-003-NL' },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        }
                                    ],
                                    existingRecords: []
                                }
                            ]
                        }
                    ]
                },
                {
                    childType: 'Sublimit',
                    isVisible: true,
                    childLoanPairs: [
                        {
                            proposedLoanId: 'a0B5g00000SUBLIM01',
                            proposedLoanName: 'Sublimit Working Capital',
                            existingLoanId: 'a0B5g00000SUBLIM02',
                            existingLoanName: 'Sublimit Working Capital (Existing)',
                            fields: [
                                {
                                    apiName: 'llc_bi__structure_hierarchy__c',
                                    label: 'Structure Hierarchy',
                                    displayLabel: 'Structure Hierarchy',
                                    proposedValue: 'Parent > Limit 1 > Sublimit WC',
                                    existingValue: 'Parent > Limit 1 > Sublimit WC'
                                },
                                {
                                    apiName: 'llc_bi__amount__c',
                                    label: 'Sublimit Amount',
                                    displayLabel: 'Sublimit Amount',
                                    proposedValue: '3,000,000.00',
                                    existingValue: '2,500,000.00'
                                },
                                {
                                    apiName: 'llc_bi__maturity_date__c',
                                    label: 'Maturity Date',
                                    displayLabel: 'Maturity Date',
                                    proposedValue: '2026-12-31',
                                    existingValue: '2025-12-31'
                                }
                            ],
                            level1Sections: [
                                {
                                    id: 'cl-2-lvl1-1768349517066',
                                    label: 'Borrowers on Sub-Limit',
                                    isVisible: true,
                                    proposedRecords: [
                                        {
                                            id: 'sl-bs-prop-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Industrial Holdings B.V.'
                                                },
                                                {
                                                    apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                    label: 'BC ID',
                                                    displayLabel: 'BC ID',
                                                    value: 'BC-001-NL'
                                                },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        },
                                        {
                                            id: 'sl-bs-prop-2',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Trading B.V.'
                                                },
                                                {
                                                    apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                    label: 'BC ID',
                                                    displayLabel: 'BC ID',
                                                    value: 'BC-004-NL'
                                                },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Co-Borrower' }
                                            ]
                                        }
                                    ],
                                    existingRecords: [
                                        {
                                            id: 'sl-bs-exist-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Industrial Holdings B.V.'
                                                },
                                                {
                                                    apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                    label: 'BC ID',
                                                    displayLabel: 'BC ID',
                                                    value: 'BC-001-NL'
                                                },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        }
                                    ]
                                }
                            ]
                        },
                        {
                            proposedLoanId: 'a0B5g00000SUBLIM03',
                            proposedLoanName: 'Sublimit Overdraft',
                            existingLoanId: 'a0B5g00000SUBLIM04',
                            existingLoanName: 'Sublimit Overdraft (Existing)',
                            fields: [
                                {
                                    apiName: 'llc_bi__structure_hierarchy__c',
                                    label: 'Structure Hierarchy',
                                    displayLabel: 'Structure Hierarchy',
                                    proposedValue: 'Parent > Limit 1 > Sublimit OD',
                                    existingValue: 'Parent > Limit 1 > Sublimit OD'
                                },
                                {
                                    apiName: 'llc_bi__amount__c',
                                    label: 'Sublimit Amount',
                                    displayLabel: 'Sublimit Amount',
                                    proposedValue: '2,000,000.00',
                                    existingValue: '1,500,000.00'
                                },
                                {
                                    apiName: 'llc_bi__maturity_date__c',
                                    label: 'Maturity Date',
                                    displayLabel: 'Maturity Date',
                                    proposedValue: '2025-06-30',
                                    existingValue: '2024-06-30'
                                }
                            ],
                            level1Sections: [
                                {
                                    id: 'cl-2-lvl1-1768349517067',
                                    label: 'Borrowers on Sub-Limit',
                                    isVisible: true,
                                    proposedRecords: [
                                        {
                                            id: 'sl2-bs-prop-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Manufacturing B.V.'
                                                },
                                                {
                                                    apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                    label: 'BC ID',
                                                    displayLabel: 'BC ID',
                                                    value: 'BC-002-NL'
                                                },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        }
                                    ],
                                    existingRecords: [
                                        {
                                            id: 'sl2-bs-exist-1',
                                            fields: [
                                                {
                                                    apiName: 'LLC_BI__Account__r.name',
                                                    label: 'Borrower Name',
                                                    displayLabel: 'Borrower Name',
                                                    value: 'Acme Manufacturing B.V.'
                                                },
                                                {
                                                    apiName: 'LLC_BI__Account__r.cm_bc_id__c',
                                                    label: 'BC ID',
                                                    displayLabel: 'BC ID',
                                                    value: 'BC-002-NL'
                                                },
                                                { apiName: 'llc_bi__borrower_type__c', label: 'Type', displayLabel: 'Type', value: 'Borrower' }
                                            ]
                                        }
                                    ]
                                }
                            ]
                        }
                    ]
                }
            ]
        }
    ]
};

export default MOCK_DATA;
