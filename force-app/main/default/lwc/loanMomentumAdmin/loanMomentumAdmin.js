import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getConfig from '@salesforce/apex/LoanMomentumConfigController.getConfig';
import saveConfigWithExtension from '@salesforce/apex/LoanMomentumConfigController.saveConfigWithExtension';
import getObjectFields from '@salesforce/apex/LoanMomentumConfigController.getObjectFields';

export default class LoanMomentumAdmin extends LightningElement {
    @track config;
    @track loadError;
    @track rawJson;
    @track isSaving = false;

    // --- Tab state ---
    @track activeTab = 'config'; // 'config' or 'ai'

    // --- Field cache (survives modal close) ---
    fieldCache = new Map();

    // --- Field picker state (simplified for speed) ---
    @track isFieldPickerOpen = false;
    @track fieldPickerTitle = '';
    @track fieldPickerFields = [];            // Direct fields only
    @track fieldPickerLookups = [];           // Lookup relationships (collapsed by default)
    @track fieldPickerSelectedFields = [];
    @track fieldPickerSearchTerm = '';
    @track fieldPickerIsLoading = false;
    fieldPickerContext = null;
    fieldPickerSearchTimer = null;
    fieldPickerObjectName = '';

    // --- Field display settings (override) modal ---
    @track isFieldDetailOpen = false;
    @track fieldDetailTitle = '';
    @track fieldDetailApiName = '';
    @track fieldDetailDefaultLabel = '';
    @track fieldDetailLabel = '';
    @track fieldDetailHelpText = '';
    fieldDetailContext;

    // --- Condition Modal state ---
    @track isConditionModalOpen = false;
    @track conditionModalTitle = '';
    @track conditionModalMode = 'sectionVisibility';
    @track conditionModalHasRecordFilter = false;
    @track conditionIsLoading = false;
    conditionContext = null;

    // Section Visibility filters
    @track sectionVisibilityRows = [];
    @track sectionVisibilityLogicMode = 'ALL';
    @track sectionVisibilityLogicExpression = '';

    // Record Filter filters
    @track recordFilterRows = [];
    @track recordFilterLogicMode = 'ALL';
    @track recordFilterLogicExpression = '';

    // Field browser for condition modal (same structure as field picker)
    @track conditionFields = [];           // Direct fields
    @track conditionLookups = [];          // Lookup relationships
    @track conditionFieldSearchTerm = '';
    @track activeConditionIndex = 0;
    conditionSearchTimer = null;
    conditionObjectName = '';

    // -----------------------------
    // WIRE: load configuration JSON
    // -----------------------------
    wiredConfigResult;

    @wire(getConfig)
    wiredConfig(value) {
        this.wiredConfigResult = value;
        const { error, data } = value;
        if (data) {
            this.loadError = null;
            try {
                this.config = JSON.parse(data.configJson || '{}');
            } catch (e) {
                this.config = this.getEmptyConfigSkeleton();
            }

            // Merge configJson2 if present (contains level3, level4, childLoans)
            if (data.configJson2) {
                try {
                    const extConfig = JSON.parse(data.configJson2);
                    if (extConfig.level3 && extConfig.level3.length > 0) {
                        this.config.level3 = extConfig.level3;
                    }
                    if (extConfig.level4 && extConfig.level4.length > 0) {
                        this.config.level4 = extConfig.level4;
                    }
                    if (extConfig.childLoans && extConfig.childLoans.length > 0) {
                        this.config.childLoans = extConfig.childLoans;
                    }
                } catch (e2) {
                    // Silently handle unparseable configJson2
                }
            }

            this.ensureConfigShape();
            this.refreshRawJson();
        } else if (error) {
            this.loadError = error;
            this.config = this.getEmptyConfigSkeleton();
            this.ensureConfigShape();
            this.refreshRawJson();
        }
    }

    // -----------------------------
    // BASIC GETTERS
    // -----------------------------
    get isLoading() {
        return !this.config && !this.loadError;
    }

    get loadErrorMessage() {
        if (!this.loadError) return '';
        if (this.loadError?.body?.message) return this.loadError.body.message;
        if (this.loadError?.message) return this.loadError.message;
        if (typeof this.loadError === 'string') return this.loadError;
        return 'Unknown error occurred';
    }

    // Tab getters
    get showConfigTab() {
        return this.activeTab === 'config';
    }

    get showAITab() {
        return this.activeTab === 'ai';
    }

    get configTabClass() {
        return this.activeTab === 'config' ? 'lm-admin__tab lm-admin__tab--active' : 'lm-admin__tab';
    }

    get aiTabClass() {
        return this.activeTab === 'ai' ? 'lm-admin__tab lm-admin__tab--active' : 'lm-admin__tab';
    }

    get hasLevel1() {
        return this.config && Array.isArray(this.config.level1) && this.config.level1.length > 0;
    }
    get noLevel1() { return !this.hasLevel1; }

    get hasLevel2() {
        return this.config && Array.isArray(this.config.level2) && this.config.level2.length > 0;
    }
    get noLevel2() { return !this.hasLevel2; }

    get hasLevel3() {
        return this.config && Array.isArray(this.config.level3) && this.config.level3.length > 0;
    }
    get noLevel3() { return !this.hasLevel3; }

    get hasLevel4() {
        return this.config && Array.isArray(this.config.level4) && this.config.level4.length > 0;
    }
    get noLevel4() { return !this.hasLevel4; }

    get hasChildLoans() {
        return this.config && Array.isArray(this.config.childLoans) && this.config.childLoans.length > 0;
    }
    get noChildLoans() { return !this.hasChildLoans; }

    get childLoansWithFlags() {
        if (!this.config || !Array.isArray(this.config.childLoans)) {
            return [];
        }
        return this.config.childLoans.map((cl) => ({
            ...cl,
            hasLevel1: cl.level1 && cl.level1.length > 0
        }));
    }

    get childLoanTypeOptions() {
        return [
            { label: 'Limit', value: 'limit' },
            { label: 'Sub-Limit', value: 'sublimit' }
        ];
    }

    get hasProductPackageSections() {
        return this.config && Array.isArray(this.config.productPackageSections) && this.config.productPackageSections.length > 0;
    }
    get noProductPackageSections() { return !this.hasProductPackageSections; }

    get hasLoanSections() {
        return this.config && Array.isArray(this.config.loanSections) && this.config.loanSections.length > 0;
    }
    get noLoanSections() { return !this.hasLoanSections; }

    get productPackageSectionTypeOptions() {
        return [
            { label: 'Fields (from Product Package)', value: 'fields' },
            { label: 'Related Records (child object)', value: 'related' }
        ];
    }

    get productPackageSectionsWithFlags() {
        if (!this.config || !Array.isArray(this.config.productPackageSections)) {
            return [];
        }
        return this.config.productPackageSections.map((sec) => ({
            ...sec,
            isRelatedType: sec.sectionType === 'related',
            hasRecordFilter: sec.sectionType === 'related'
        }));
    }

    get loanSectionsWithFlags() {
        if (!this.config || !Array.isArray(this.config.loanSections)) {
            return [];
        }
        return this.config.loanSections.map((sec) => ({
            ...sec
        }));
    }

    get saveDisabled() {
        return !this.config || this.isSaving;
    }

    get saveLabel() {
        return this.isSaving ? 'Saving…' : 'Save configuration';
    }

    // --- Condition summaries ---
    get productPackageConditionSummary() {
        return this.getConditionSummary(this.config?.productPackage?.sectionVisibility);
    }

    get loanConditionSummary() {
        return this.getConditionSummary(this.config?.loan?.sectionVisibility);
    }

    getConditionSummary(rules) {
        if (!rules || !rules.conditions || rules.conditions.length === 0) {
            return 'No rules defined';
        }
        const count = rules.conditions.length;
        if (rules.logicType === 'CUSTOM' && rules.logicExpression) {
            return `${count} rule(s), logic: ${rules.logicExpression}`;
        }
        if (rules.logicType === 'ANY') {
            return `${count} rule(s), ANY true`;
        }
        return `${count} rule(s), ALL true`;
    }

    getConditionSummaryForSection(sec, filterType) {
        const rules = filterType === 'recordFilter' ? sec?.recordFilter : sec?.sectionVisibility;
        return this.getConditionSummary(rules);
    }

    // -----------------------------
    // FIELD PICKER: DERIVED FLAGS
    // -----------------------------
    get hasFieldPickerFields() {
        return (this.filteredFields || []).length > 0;
    }

    get hasFieldPickerLookups() {
        return (this.filteredLookups || []).length > 0;
    }

    get hasSelectedFields() {
        return (this.fieldPickerSelectedFields || []).length > 0;
    }

    get noSelectedFields() {
        return !this.fieldPickerSelectedFields || this.fieldPickerSelectedFields.length === 0;
    }

    // Filter direct fields based on search (optimized)
    get filteredFields() {
        const term = this.fieldPickerSearchTerm;
        const fields = this.fieldPickerFields;
        if (!fields || !fields.length) return [];
        if (!term) return fields;
        return fields.filter(f => 
            f.apiName.toLowerCase().includes(term) || 
            f.label.toLowerCase().includes(term)
        );
    }

    // Filter lookups based on search (optimized)
    get filteredLookups() {
        const term = this.fieldPickerSearchTerm;
        const lookups = this.fieldPickerLookups;
        if (!lookups || !lookups.length) return [];
        if (!term) return lookups;
        
        const results = [];
        for (let i = 0; i < lookups.length; i++) {
            const lookup = lookups[i];
            const match = lookup.label.toLowerCase().includes(term) ||
                          lookup.relatedObject.toLowerCase().includes(term);
            
            if (match) {
                results.push(lookup);
            } else if (lookup.expanded && lookup.fields.length) {
                const matchedFields = lookup.fields.filter(f =>
                    f.apiName.toLowerCase().includes(term) || 
                    f.label.toLowerCase().includes(term)
                );
                if (matchedFields.length) {
                    results.push({ ...lookup, fields: matchedFields });
                }
            }
        }
        return results;
    }

    // --- Condition modal derived flags ---
    get conditionRows() {
        return this.conditionModalMode === 'sectionVisibility'
            ? this.sectionVisibilityRows
            : this.recordFilterRows;
    }

    get conditionLogicMode() {
        return this.conditionModalMode === 'sectionVisibility'
            ? this.sectionVisibilityLogicMode
            : this.recordFilterLogicMode;
    }

    get conditionLogicExpression() {
        return this.conditionModalMode === 'sectionVisibility'
            ? this.sectionVisibilityLogicExpression
            : this.recordFilterLogicExpression;
    }

    get hasConditionRows() {
        return this.conditionRows && this.conditionRows.length > 0;
    }
    get noConditionRows() { return !this.hasConditionRows; }

    // Filter condition direct fields (optimized)
    get filteredConditionFields() {
        const term = this.conditionFieldSearchTerm;
        const fields = this.conditionFields;
        if (!fields || !fields.length) return [];
        if (!term) return fields;
        return fields.filter(f => 
            f.apiName.toLowerCase().includes(term) || 
            f.label.toLowerCase().includes(term)
        );
    }

    // Filter condition lookups (optimized)
    get filteredConditionLookups() {
        const term = this.conditionFieldSearchTerm;
        const lookups = this.conditionLookups;
        if (!lookups || !lookups.length) return [];
        if (!term) return lookups;
        
        const results = [];
        for (let i = 0; i < lookups.length; i++) {
            const lookup = lookups[i];
            const match = lookup.label.toLowerCase().includes(term) ||
                          lookup.relatedObject.toLowerCase().includes(term);
            
            if (match) {
                results.push(lookup);
            } else if (lookup.expanded && lookup.fields.length) {
                const matchedFields = lookup.fields.filter(f =>
                    f.apiName.toLowerCase().includes(term) || 
                    f.label.toLowerCase().includes(term)
                );
                if (matchedFields.length) {
                    results.push({ ...lookup, fields: matchedFields });
                }
            }
        }
        return results;
    }

    get hasConditionFields() {
        return this.conditionFields && this.conditionFields.length > 0;
    }

    get hasConditionLookups() {
        return this.conditionLookups && this.conditionLookups.length > 0;
    }

    get conditionLogicModeIsCustom() {
        return this.conditionLogicMode === 'CUSTOM';
    }

    get isSectionVisibilityMode() {
        return this.conditionModalMode === 'sectionVisibility';
    }

    get isRecordFilterMode() {
        return this.conditionModalMode === 'recordFilter';
    }

    get sectionVisibilityTabClass() {
        return this.conditionModalMode === 'sectionVisibility'
            ? 'lm-modal__tab lm-modal__tab--active'
            : 'lm-modal__tab';
    }

    get recordFilterTabClass() {
        return this.conditionModalMode === 'recordFilter'
            ? 'lm-modal__tab lm-modal__tab--active'
            : 'lm-modal__tab';
    }

    get conditionLogicLabel() {
        return this.conditionModalMode === 'recordFilter'
            ? 'Show record when...'
            : 'Show section when...';
    }

    // -----------------------------
    // CONFIG SHAPE HELPERS
    // -----------------------------
    getEmptyFilterRules() {
        return {
            conditions: [],
            logicType: 'ALL',
            logicExpression: ''
        };
    }

    getEmptyConfigSkeleton() {
        return {
            productPackage: {
                objectApiName: 'LLC_BI__Product_Package__c',
                fields: 'Name',
                instructionalText: '',
                fieldOverrides: {},
                sectionVisibility: this.getEmptyFilterRules()
            },
            productPackageSections: [],
            loan: {
                objectApiName: 'LLC_BI__Loan__c',
                lookupToProductPackage: 'LLC_BI__Product_Package__c',
                fields: 'Name,cm_GFID__c,LLC_BI__Amount__c',
                instructionalText: '',
                fieldOverrides: {},
                sectionVisibility: this.getEmptyFilterRules()
            },
            loanSections: [],
            level1: [],
            level2: [],
            level3: [],
            level4: [],
            childLoans: []
        };
    }

    get conditionOperatorOptions() {
        return [
            { label: 'Equal', value: 'EQUAL' },
            { label: 'Not equal', value: 'NOT_EQUAL' },
            { label: 'Contains', value: 'CONTAINS' },
            { label: 'Does not contain', value: 'NOT_CONTAINS' },
            { label: 'Starts with', value: 'STARTS_WITH' },
            { label: 'Greater than', value: 'GT' },
            { label: 'Less than', value: 'LT' },
            { label: 'Greater or equal', value: 'GTE' },
            { label: 'Less or equal', value: 'LTE' },
            { label: 'Is null / blank', value: 'IS_NULL' },
            { label: 'Is not null / blank', value: 'IS_NOT_NULL' }
        ];
    }

    get conditionLogicOptions() {
        return [
            { label: 'All filters are true', value: 'ALL' },
            { label: 'Any filter is true', value: 'ANY' },
            { label: 'The filter logic is met', value: 'CUSTOM' }
        ];
    }

    ensureConfigShape() {
        if (!this.config) {
            this.config = this.getEmptyConfigSkeleton();
            return;
        }

        // Product Package - migrate conditionalRules to sectionVisibility
        if (!this.config.productPackage) {
            this.config.productPackage = this.getEmptyConfigSkeleton().productPackage;
        } else {
            if (!this.config.productPackage.objectApiName) {
                this.config.productPackage.objectApiName = 'LLC_BI__Product_Package__c';
            }
            if (this.config.productPackage.fields == null) {
                this.config.productPackage.fields = 'Name';
            }
            if (this.config.productPackage.instructionalText == null) {
                this.config.productPackage.instructionalText = '';
            }
            if (!this.config.productPackage.fieldOverrides) {
                this.config.productPackage.fieldOverrides = {};
            }
            if (this.config.productPackage.conditionalRules && !this.config.productPackage.sectionVisibility) {
                this.config.productPackage.sectionVisibility = this.config.productPackage.conditionalRules;
                delete this.config.productPackage.conditionalRules;
            }
            if (!this.config.productPackage.sectionVisibility) {
                this.config.productPackage.sectionVisibility = this.getEmptyFilterRules();
            }
        }

        // Product Package Sections
        if (!Array.isArray(this.config.productPackageSections)) {
            this.config.productPackageSections = [];
        }
        for (let i = 0; i < this.config.productPackageSections.length; i++) {
            const sec = this.config.productPackageSections[i] || {};
            let sectionVisibility = sec.sectionVisibility;
            let recordFilter = sec.recordFilter;
            if (sec.conditionalRules && !sectionVisibility) {
                sectionVisibility = sec.conditionalRules;
            }
            this.config.productPackageSections[i] = {
                id: sec.id || `pp-section-${Date.now()}-${i}`,
                label: sec.label || `PP Section ${i + 1}`,
                sectionType: sec.sectionType || 'fields',
                fields: sec.fields || '',
                instructionalText: sec.instructionalText || '',
                childObjectApiName: sec.childObjectApiName || '',
                lookupToProductPackage: sec.lookupToProductPackage || '',
                fieldOverrides: sec.fieldOverrides || {},
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: recordFilter || this.getEmptyFilterRules(),
                displayIndex: i + 1
            };
        }

        // Loan - migrate conditionalRules to sectionVisibility
        if (!this.config.loan) {
            this.config.loan = this.getEmptyConfigSkeleton().loan;
        } else {
            if (!this.config.loan.objectApiName) {
                this.config.loan.objectApiName = 'LLC_BI__Loan__c';
            }
            if (!this.config.loan.lookupToProductPackage) {
                this.config.loan.lookupToProductPackage = 'LLC_BI__Product_Package__c';
            }
            if (this.config.loan.fields == null) {
                this.config.loan.fields = 'Name,cm_GFID__c,LLC_BI__Amount__c';
            }
            if (this.config.loan.instructionalText == null) {
                this.config.loan.instructionalText = '';
            }
            if (!this.config.loan.fieldOverrides) {
                this.config.loan.fieldOverrides = {};
            }
            if (this.config.loan.conditionalRules && !this.config.loan.sectionVisibility) {
                this.config.loan.sectionVisibility = this.config.loan.conditionalRules;
                delete this.config.loan.conditionalRules;
            }
            if (!this.config.loan.sectionVisibility) {
                this.config.loan.sectionVisibility = this.getEmptyFilterRules();
            }
        }

        // Loan Sections
        if (!Array.isArray(this.config.loanSections)) {
            this.config.loanSections = [];
        }
        for (let i = 0; i < this.config.loanSections.length; i++) {
            const sec = this.config.loanSections[i] || {};
            let sectionVisibility = sec.sectionVisibility;
            if (sec.conditionalRules && !sectionVisibility) {
                sectionVisibility = sec.conditionalRules;
            }
            this.config.loanSections[i] = {
                id: sec.id || `loan-section-${Date.now()}-${i}`,
                label: sec.label || `Loan Section ${i + 1}`,
                fields: sec.fields || '',
                instructionalText: sec.instructionalText || '',
                fieldOverrides: sec.fieldOverrides || {},
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                displayIndex: i + 1
            };
        }

        if (!Array.isArray(this.config.level1)) {
            this.config.level1 = [];
        }
        if (!Array.isArray(this.config.level2)) {
            this.config.level2 = [];
        }
        if (!Array.isArray(this.config.level3)) {
            this.config.level3 = [];
        }
        if (!Array.isArray(this.config.level4)) {
            this.config.level4 = [];
        }
        if (!Array.isArray(this.config.childLoans)) {
            this.config.childLoans = [];
        }

        // Normalise Level 1
        for (let i = 0; i < this.config.level1.length; i++) {
            const row = this.config.level1[i] || {};
            let sectionVisibility = row.sectionVisibility;
            let recordFilter = row.recordFilter;
            if (row.conditionalRules && !sectionVisibility) {
                sectionVisibility = row.conditionalRules;
            }
            this.config.level1[i] = {
                id: row.id || `lvl1-${i + 1}`,
                label: row.label || '',
                objectApiName: row.objectApiName || '',
                lookupToLoan: row.lookupToLoan || '',
                fields: row.fields || '',
                comparisonKeyField: row.comparisonKeyField || '',
                instructionalText: row.instructionalText || '',
                displayIndex: i + 1,
                fieldOverrides: row.fieldOverrides || {},
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: recordFilter || this.getEmptyFilterRules()
            };
        }

        // Normalise Level 2
        for (let i = 0; i < this.config.level2.length; i++) {
            const row = this.config.level2[i] || {};
            let sectionVisibility = row.sectionVisibility;
            let recordFilter = row.recordFilter;
            if (row.conditionalRules && !sectionVisibility) {
                sectionVisibility = row.conditionalRules;
            }
            this.config.level2[i] = {
                id: row.id || `lvl2-${i + 1}`,
                label: row.label || '',
                junctionObjectApiName: row.junctionObjectApiName || '',
                junctionLookupToLoan: row.junctionLookupToLoan || '',
                junctionLookupToTarget: row.junctionLookupToTarget || '',
                junctionFields: row.junctionFields || '',
                targetObjectApiName: row.targetObjectApiName || '',
                targetFields: row.targetFields || '',
                comparisonKeyField: row.comparisonKeyField || '',
                instructionalText: row.instructionalText || '',
                displayIndex: i + 1,
                junctionFieldOverrides: row.junctionFieldOverrides || {},
                targetFieldOverrides: row.targetFieldOverrides || {},
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: recordFilter || this.getEmptyFilterRules(),
                enableBaselineCapture: row.enableBaselineCapture !== false
            };
        }

        // Normalise Level 3
        for (let i = 0; i < this.config.level3.length; i++) {
            const row = this.config.level3[i] || {};
            let sectionVisibility = row.sectionVisibility;
            let recordFilter = row.recordFilter;
            if (row.conditionalRules && !sectionVisibility) {
                sectionVisibility = row.conditionalRules;
            }
            this.config.level3[i] = {
                id: row.id || `lvl3-${i + 1}`,
                label: row.label || '',
                parentObjectApiName: row.parentObjectApiName || '',
                parentLookupToLoan: row.parentLookupToLoan || '',
                parentFields: row.parentFields || '',
                comparisonKeyField: row.comparisonKeyField || '',
                nestedChildObjectApiName: row.nestedChildObjectApiName || '',
                nestedChildLookupToParent: row.nestedChildLookupToParent || '',
                nestedChildFields: row.nestedChildFields || '',
                nestedComparisonKeyField: row.nestedComparisonKeyField || '',
                nestedChildrenLabel: row.nestedChildrenLabel || '',
                instructionalText: row.instructionalText || '',
                displayIndex: i + 1,
                parentFieldOverrides: row.parentFieldOverrides || {},
                nestedChildFieldOverrides: row.nestedChildFieldOverrides || {},
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: recordFilter || this.getEmptyFilterRules()
            };
        }

        // Normalise Level 4 (Collateral: Pledge → Collateral → Owners/Groups/Valuations)
        for (let i = 0; i < this.config.level4.length; i++) {
            const row = this.config.level4[i] || {};
            let sectionVisibility = row.sectionVisibility;
            let recordFilter = row.recordFilter;
            if (row.conditionalRules && !sectionVisibility) {
                sectionVisibility = row.conditionalRules;
            }

            // Normalize owners sub-config
            const owners = row.owners || {};
            const normalizedOwners = {
                id: owners.id || 'owners',
                label: owners.label || 'Owners',
                objectApiName: owners.objectApiName || '',
                lookupToCollateral: owners.lookupToCollateral || '',
                fields: owners.fields || '',
                comparisonKeyField: owners.comparisonKeyField || '',
                fieldOverrides: owners.fieldOverrides || {},
                recordFilter: owners.recordFilter || this.getEmptyFilterRules()
            };

            // Normalize groups sub-config (with nested asset support)
            const groups = row.groups || {};
            const normalizedGroups = {
                id: groups.id || 'groups',
                label: groups.label || 'Groups',
                objectApiName: groups.objectApiName || '',
                lookupToCollateral: groups.lookupToCollateral || '',
                fields: groups.fields || '',
                comparisonKeyField: groups.comparisonKeyField || '',
                fieldOverrides: groups.fieldOverrides || {},
                nestedChildObjectApiName: groups.nestedChildObjectApiName || '',
                nestedChildLookupField: groups.nestedChildLookupField || '',
                nestedChildFields: groups.nestedChildFields || '',
                nestedComparisonKeyField: groups.nestedComparisonKeyField || '',
                nestedChildLabel: groups.nestedChildLabel || 'Assets',
                nestedFieldOverrides: groups.nestedFieldOverrides || {},
                nestedChildCollateralLookup: groups.nestedChildCollateralLookup || '',
                nestedChildCollateralFields: groups.nestedChildCollateralFields || '',
                nestedChildCollateralFieldOverrides: groups.nestedChildCollateralFieldOverrides || {},
                deepNestedObjectApiName: groups.deepNestedObjectApiName || '',
                deepNestedLookupField: groups.deepNestedLookupField || '',
                deepNestedFields: groups.deepNestedFields || '',
                deepNestedComparisonKeyField: groups.deepNestedComparisonKeyField || '',
                deepNestedLabel: groups.deepNestedLabel || 'Valuations',
                deepNestedFieldOverrides: groups.deepNestedFieldOverrides || {},
                recordFilter: groups.recordFilter || this.getEmptyFilterRules()
            };

            // Normalize valuations sub-config
            const valuations = row.valuations || {};
            const normalizedValuations = {
                id: valuations.id || 'valuations',
                label: valuations.label || 'Valuations',
                objectApiName: valuations.objectApiName || '',
                lookupToCollateral: valuations.lookupToCollateral || '',
                fields: valuations.fields || '',
                comparisonKeyField: valuations.comparisonKeyField || '',
                fieldOverrides: valuations.fieldOverrides || {},
                recordFilter: valuations.recordFilter || this.getEmptyFilterRules()
            };

            this.config.level4[i] = {
                id: row.id || `lvl4-${i + 1}`,
                label: row.label || '',
                instructionalText: row.instructionalText || '',
                pledgeObjectApiName: row.pledgeObjectApiName || '',
                pledgeLookupToLoan: row.pledgeLookupToLoan || '',
                pledgeLookupToCollateral: row.pledgeLookupToCollateral || '',
                pledgeFields: row.pledgeFields || '',
                pledgeComparisonKeyField: row.pledgeComparisonKeyField || '',
                pledgeFieldOverrides: row.pledgeFieldOverrides || {},
                collateralObjectApiName: row.collateralObjectApiName || '',
                collateralFields: row.collateralFields || '',
                collateralComparisonKeyField: row.collateralComparisonKeyField || '',
                collateralFieldOverrides: row.collateralFieldOverrides || {},
                owners: normalizedOwners,
                groups: normalizedGroups,
                valuations: normalizedValuations,
                displayIndex: i + 1,
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: recordFilter || this.getEmptyFilterRules(),
                enableBaselineCapture: row.enableBaselineCapture !== false
            };
        }

        // Normalise Child Loans (Limits/Sub-Limits)
        for (let i = 0; i < this.config.childLoans.length; i++) {
            const row = this.config.childLoans[i] || {};
            let sectionVisibility = row.sectionVisibility;
            let recordFilter = row.recordFilter;
            if (row.conditionalRules && !sectionVisibility) {
                sectionVisibility = row.conditionalRules;
            }

            // Normalize nested level1 for child loans
            const childLevel1 = Array.isArray(row.level1) ? row.level1.map((l1, l1Idx) => ({
                id: l1.id || `cl-${i + 1}-lvl1-${l1Idx + 1}`,
                label: l1.label || '',
                objectApiName: l1.objectApiName || '',
                lookupToLoan: l1.lookupToLoan || '',
                fields: l1.fields || '',
                comparisonKeyField: l1.comparisonKeyField || '',
                instructionalText: l1.instructionalText || '',
                displayIndex: l1Idx + 1,
                fieldOverrides: l1.fieldOverrides || {},
                sectionVisibility: l1.sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: l1.recordFilter || this.getEmptyFilterRules()
            })) : [];

            this.config.childLoans[i] = {
                id: row.id || `childloan-${i + 1}`,
                label: row.label || '',
                childType: row.childType || 'limit',
                identifierField: row.identifierField || '',
                parentLookupField: row.parentLookupField || '',
                fields: row.fields || '',
                instructionalText: row.instructionalText || '',
                displayIndex: i + 1,
                fieldOverrides: row.fieldOverrides || {},
                sectionVisibility: sectionVisibility || this.getEmptyFilterRules(),
                recordFilter: recordFilter || this.getEmptyFilterRules(),
                level1: childLevel1
            };
        }
    }

    refreshRawJson() {
        try {
            this.rawJson = JSON.stringify(this.config, null, 2);
        } catch (e) {
            this.rawJson = '{}';
        }
    }

    // -----------------------------
    // FIELD CACHE HELPER
    // -----------------------------
    async getFieldsWithCache(objectApiName) {
        if (!objectApiName) return [];

        // Check cache first
        if (this.fieldCache.has(objectApiName)) {
            return this.fieldCache.get(objectApiName);
        }

        // Fetch and cache
        try {
            const fields = await getObjectFields({ objectApiName });
            const normalized = (fields || []).map(f => ({
                apiName: f.apiName,
                label: f.label,
                dataType: f.dataType || 'STRING'
            }));
            this.fieldCache.set(objectApiName, normalized);
            return normalized;
        } catch (e) {
            return [];
        }
    }

    // -----------------------------
    // CHANGE HANDLERS (ROOT, LOAN)
    // -----------------------------
    handleProductPackageChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        if (!this.config.productPackage) {
            this.config.productPackage = {};
        }
        this.config.productPackage[field] = value;
        this.refreshRawJson();
    }

    handleLoanChange(event) {
        const field = event.target.dataset.field;
        const value = event.target.value;
        if (!this.config.loan) {
            this.config.loan = {};
        }
        this.config.loan[field] = value;
        this.refreshRawJson();
    }

    // -----------------------------
    // LEVEL 1, LEVEL 2, LEVEL 3: ADD / REMOVE / UPDATE / REORDER
    // -----------------------------
    handleAddLevelRow(event) {
        const level = event.currentTarget.dataset.level;
        if (!this.config[level]) {
            this.config[level] = [];
        }

        if (level === 'level1') {
            const idx = this.config.level1.length + 1;
            this.config.level1.push({
                id: `lvl1-${idx}`,
                label: '',
                objectApiName: '',
                lookupToLoan: '',
                fields: '',
                comparisonKeyField: '',
                instructionalText: '',
                filterExpression: '',
                displayIndex: idx,
                fieldOverrides: {},
                sectionVisibility: this.getEmptyFilterRules(),
                recordFilter: this.getEmptyFilterRules()
            });
        } else if (level === 'level2') {
            const idx = this.config.level2.length + 1;
            this.config.level2.push({
                id: `lvl2-${idx}`,
                label: '',
                junctionObjectApiName: '',
                junctionLookupToLoan: '',
                junctionLookupToTarget: '',
                junctionFields: '',
                targetObjectApiName: '',
                targetFields: '',
                comparisonKeyField: '',
                instructionalText: '',
                filterExpression: '',
                displayIndex: idx,
                junctionFieldOverrides: {},
                targetFieldOverrides: {},
                sectionVisibility: this.getEmptyFilterRules(),
                recordFilter: this.getEmptyFilterRules(),
                enableBaselineCapture: true
            });
        } else if (level === 'level3') {
            const idx = this.config.level3.length + 1;
            this.config.level3.push({
                id: `lvl3-${idx}`,
                label: '',
                parentObjectApiName: '',
                parentLookupToLoan: '',
                parentFields: '',
                comparisonKeyField: '',
                nestedChildObjectApiName: '',
                nestedChildLookupToParent: '',
                nestedChildFields: '',
                nestedComparisonKeyField: '',
                nestedChildrenLabel: '',
                instructionalText: '',
                filterExpression: '',
                displayIndex: idx,
                parentFieldOverrides: {},
                nestedChildFieldOverrides: {},
                sectionVisibility: this.getEmptyFilterRules(),
                recordFilter: this.getEmptyFilterRules()
            });
        } else if (level === 'level4') {
            const idx = this.config.level4.length + 1;
            this.config.level4.push({
                id: `lvl4-${idx}`,
                label: '',
                instructionalText: '',
                pledgeObjectApiName: 'LLC_BI__Loan_Collateral2__c',
                pledgeLookupToLoan: 'LLC_BI__Loan__c',
                pledgeLookupToCollateral: 'LLC_BI__Collateral__c',
                pledgeFields: '',
                pledgeComparisonKeyField: '',
                pledgeFieldOverrides: {},
                collateralObjectApiName: 'LLC_BI__Collateral__c',
                collateralFields: '',
                collateralComparisonKeyField: '',
                collateralFieldOverrides: {},
                owners: {
                    id: 'owners',
                    label: 'Owners',
                    objectApiName: 'LLC_BI__Account_Collateral__c',
                    lookupToCollateral: 'LLC_BI__Collateral__c',
                    fields: '',
                    comparisonKeyField: '',
                    fieldOverrides: {},
                    recordFilter: this.getEmptyFilterRules()
                },
                groups: {
                    id: 'groups',
                    label: 'Groups',
                    objectApiName: 'LLC_BI__Collateral_Group__c',
                    // Lookup TO the parent Collateral record (Security Right)
                    lookupToCollateral: 'LLC_BI__Collateral_Group__c',
                    fields: '',
                    comparisonKeyField: '',
                    fieldOverrides: {},
                    // Simplified model: Groups link directly to Asset Collateral
                    // No separate nested child object needed (nestedChildObjectApiName/nestedChildLookupField unused)
                    nestedChildObjectApiName: '',
                    nestedChildLookupField: '',
                    nestedChildFields: '',
                    nestedComparisonKeyField: '',
                    nestedChildLabel: 'Assets',
                    nestedFieldOverrides: {},
                    // Asset Collateral linked FROM the Group via this lookup field
                    nestedChildCollateralLookup: 'LLC_BI__Associated_Collateral__c',
                    nestedChildCollateralFields: '',
                    nestedChildCollateralFieldOverrides: {},
                    // Valuations on Asset Collateral
                    deepNestedObjectApiName: 'LLC_BI__Collateral_Valuation__c',
                    deepNestedLookupField: 'LLC_BI__Collateral__c',
                    deepNestedFields: '',
                    deepNestedComparisonKeyField: '',
                    deepNestedLabel: 'Valuations',
                    deepNestedFieldOverrides: {},
                    recordFilter: this.getEmptyFilterRules()
                },
                valuations: {
                    id: 'valuations',
                    label: 'Valuations',
                    objectApiName: 'LLC_BI__Collateral_Valuation__c',
                    lookupToCollateral: 'LLC_BI__Collateral__c',
                    fields: '',
                    comparisonKeyField: '',
                    fieldOverrides: {},
                    recordFilter: this.getEmptyFilterRules()
                },
                displayIndex: idx,
                sectionVisibility: this.getEmptyFilterRules(),
                recordFilter: this.getEmptyFilterRules(),
                enableBaselineCapture: true
            });
        }

        this.refreshRawJson();
    }

    handleRemoveLevelRow(event) {
        const level = event.currentTarget.dataset.level;
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (!this.config[level] || isNaN(index)) return;
        this.config[level].splice(index, 1);
        this.reindexLevel(level);
        this.refreshRawJson();
    }

    handleLevelChange(event) {
        const level = event.target.dataset.level;
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const value = event.target.value;

        if (!this.config[level] || isNaN(index)) return;
        if (!this.config[level][index]) return;

        this.config[level][index][field] = value;
        this.refreshRawJson();
    }

    handleCheckboxChange(event) {
        const level = event.target.dataset.level;
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const checked = event.target.checked;

        if (!this.config[level] || isNaN(index)) return;
        if (!this.config[level][index]) return;

        this.config[level][index][field] = checked;
        this.refreshRawJson();
    }

    handleMoveLevelRowUp(event) {
        const level = event.currentTarget.dataset.level;
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (!this.config[level] || isNaN(index) || index <= 0) return;
        const tmp = this.config[level][index];
        this.config[level][index] = this.config[level][index - 1];
        this.config[level][index - 1] = tmp;
        this.reindexLevel(level);
        this.refreshRawJson();
    }

    handleMoveLevelRowDown(event) {
        const level = event.currentTarget.dataset.level;
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (!this.config[level] || isNaN(index)) return;
        if (index >= this.config[level].length - 1) return;
        const tmp = this.config[level][index];
        this.config[level][index] = this.config[level][index + 1];
        this.config[level][index + 1] = tmp;
        this.reindexLevel(level);
        this.refreshRawJson();
    }

    reindexLevel(level) {
        if (!this.config[level]) return;
        for (let i = 0; i < this.config[level].length; i++) {
            this.config[level][i].displayIndex = i + 1;
        }
    }

    // -----------------------------
    // CHILD LOANS (Limits/Sub-Limits)
    // -----------------------------
    handleAddChildLoan() {
        if (!Array.isArray(this.config.childLoans)) {
            this.config.childLoans = [];
        }
        const idx = this.config.childLoans.length + 1;
        this.config.childLoans.push({
            id: `childloan-${Date.now()}`,
            label: `Child Loan ${idx}`,
            childType: 'limit',
            identifierField: 'LLC_BI__Is_Limit__c',
            parentLookupField: 'LLC_BI__ParentLoan__c',
            fields: '',
            instructionalText: '',
            displayIndex: idx,
            fieldOverrides: {},
            sectionVisibility: this.getEmptyFilterRules(),
            recordFilter: this.getEmptyFilterRules(),
            level1: []
        });
        this.refreshRawJson();
    }

    handleRemoveChildLoan(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index)) return;
        this.config.childLoans.splice(index, 1);
        this.reindexChildLoans();
        this.refreshRawJson();
    }

    handleMoveChildLoanUp(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index <= 0) return;
        const tmp = this.config.childLoans[index];
        this.config.childLoans[index] = this.config.childLoans[index - 1];
        this.config.childLoans[index - 1] = tmp;
        this.reindexChildLoans();
        this.refreshRawJson();
    }

    handleMoveChildLoanDown(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index >= this.config.childLoans.length - 1) return;
        const tmp = this.config.childLoans[index];
        this.config.childLoans[index] = this.config.childLoans[index + 1];
        this.config.childLoans[index + 1] = tmp;
        this.reindexChildLoans();
        this.refreshRawJson();
    }

    reindexChildLoans() {
        if (!Array.isArray(this.config.childLoans)) return;
        for (let i = 0; i < this.config.childLoans.length; i++) {
            this.config.childLoans[i].displayIndex = i + 1;
        }
    }

    handleChildLoanChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        let value = event.target.value;

        if (event.detail && event.detail.value !== undefined) {
            value = event.detail.value;
        }

        if (this.config.childLoans && this.config.childLoans[index]) {
            this.config.childLoans[index][field] = value;

            // Auto-update identifierField when childType changes
            if (field === 'childType') {
                const childLoan = this.config.childLoans[index];
                if (value === 'limit') {
                    childLoan.identifierField = 'LLC_BI__Is_Limit__c';
                    childLoan.label = childLoan.label || 'Limits';
                } else if (value === 'sublimit') {
                    childLoan.identifierField = 'LLC_BI__Is_Sublimit__c';
                    childLoan.label = childLoan.label || 'Sub-Limits';
                }
            }
        }
        this.refreshRawJson();
    }

    // Child Loan Level 1 handlers
    handleAddChildLoanLevel1(event) {
        const clIndex = parseInt(event.currentTarget.dataset.clindex, 10);
        if (isNaN(clIndex)) return;

        const childLoan = this.config.childLoans?.[clIndex];
        if (!childLoan) return;

        if (!Array.isArray(childLoan.level1)) {
            childLoan.level1 = [];
        }

        const idx = childLoan.level1.length + 1;
        childLoan.level1.push({
            id: `cl-${clIndex + 1}-lvl1-${Date.now()}`,
            label: '',
            objectApiName: '',
            lookupToLoan: '',
            fields: '',
            comparisonKeyField: '',
            instructionalText: '',
            displayIndex: idx,
            fieldOverrides: {},
            sectionVisibility: this.getEmptyFilterRules(),
            recordFilter: this.getEmptyFilterRules()
        });
        this.refreshRawJson();
    }

    handleRemoveChildLoanLevel1(event) {
        const clIndex = parseInt(event.currentTarget.dataset.clindex, 10);
        const l1Index = parseInt(event.currentTarget.dataset.l1index, 10);
        if (isNaN(clIndex) || isNaN(l1Index)) return;

        const childLoan = this.config.childLoans?.[clIndex];
        if (!childLoan || !Array.isArray(childLoan.level1)) return;

        childLoan.level1.splice(l1Index, 1);
        this.reindexChildLoanLevel1(childLoan);
        this.refreshRawJson();
    }

    handleChildLoanLevel1Change(event) {
        const clIndex = parseInt(event.target.dataset.clindex, 10);
        const l1Index = parseInt(event.target.dataset.l1index, 10);
        const field = event.target.dataset.field;
        const value = event.target.value;

        if (isNaN(clIndex) || isNaN(l1Index)) return;

        const childLoan = this.config.childLoans?.[clIndex];
        if (!childLoan || !childLoan.level1?.[l1Index]) return;

        childLoan.level1[l1Index][field] = value;
        this.refreshRawJson();
    }

    reindexChildLoanLevel1(childLoan) {
        if (!childLoan || !Array.isArray(childLoan.level1)) return;
        for (let i = 0; i < childLoan.level1.length; i++) {
            childLoan.level1[i].displayIndex = i + 1;
        }
    }

    // -----------------------------
    // LEVEL 4 (COLLATERAL) HANDLERS
    // -----------------------------
    handleLevel4Change(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const value = event.target.type === 'checkbox' ? event.target.checked : event.target.value;

        if (!this.config.level4 || isNaN(index)) return;
        if (!this.config.level4[index]) return;

        this.config.level4[index][field] = value;
        this.refreshRawJson();
    }

    handleLevel4SubConfigChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const subConfig = event.target.dataset.subconfig; // 'owners', 'groups', 'valuations'
        const field = event.target.dataset.field;
        const value = event.target.value;

        if (!this.config.level4 || isNaN(index)) return;
        const level4Row = this.config.level4[index];
        if (!level4Row || !level4Row[subConfig]) return;

        level4Row[subConfig][field] = value;
        this.refreshRawJson();
    }

    // -----------------------------
    // PRODUCT PACKAGE SECTIONS
    // -----------------------------
    handleAddProductPackageSection() {
        if (!Array.isArray(this.config.productPackageSections)) {
            this.config.productPackageSections = [];
        }
        const idx = this.config.productPackageSections.length + 1;
        this.config.productPackageSections.push({
            id: `pp-section-${Date.now()}`,
            label: `PP Section ${idx}`,
            sectionType: 'fields',
            fields: '',
            instructionalText: '',
            childObjectApiName: '',
            lookupToProductPackage: '',
            fieldOverrides: {},
            sectionVisibility: this.getEmptyFilterRules(),
            recordFilter: this.getEmptyFilterRules(),
            displayIndex: idx
        });
        this.refreshRawJson();
    }

    handleRemoveProductPackageSection(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index)) return;
        this.config.productPackageSections.splice(index, 1);
        this.reindexProductPackageSections();
        this.refreshRawJson();
    }

    handleMoveProductPackageSectionUp(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index <= 0) return;
        const tmp = this.config.productPackageSections[index];
        this.config.productPackageSections[index] = this.config.productPackageSections[index - 1];
        this.config.productPackageSections[index - 1] = tmp;
        this.reindexProductPackageSections();
        this.refreshRawJson();
    }

    handleMoveProductPackageSectionDown(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index >= this.config.productPackageSections.length - 1) return;
        const tmp = this.config.productPackageSections[index];
        this.config.productPackageSections[index] = this.config.productPackageSections[index + 1];
        this.config.productPackageSections[index + 1] = tmp;
        this.reindexProductPackageSections();
        this.refreshRawJson();
    }

    reindexProductPackageSections() {
        if (!Array.isArray(this.config.productPackageSections)) return;
        for (let i = 0; i < this.config.productPackageSections.length; i++) {
            this.config.productPackageSections[i].displayIndex = i + 1;
        }
    }

    handleProductPackageSectionChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        let value = event.target.value;

        if (event.detail && event.detail.value !== undefined) {
            value = event.detail.value;
        }

        if (this.config.productPackageSections && this.config.productPackageSections[index]) {
            this.config.productPackageSections[index][field] = value;
        }
        this.refreshRawJson();
    }

    // -----------------------------
    // LOAN SECTIONS
    // -----------------------------
    handleAddLoanSection() {
        if (!Array.isArray(this.config.loanSections)) {
            this.config.loanSections = [];
        }
        const idx = this.config.loanSections.length + 1;
        this.config.loanSections.push({
            id: `loan-section-${Date.now()}`,
            label: `Loan Section ${idx}`,
            fields: '',
            instructionalText: '',
            fieldOverrides: {},
            sectionVisibility: this.getEmptyFilterRules(),
            displayIndex: idx
        });
        this.refreshRawJson();
    }

    handleRemoveLoanSection(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index)) return;
        this.config.loanSections.splice(index, 1);
        this.reindexLoanSections();
        this.refreshRawJson();
    }

    handleMoveLoanSectionUp(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index <= 0) return;
        const tmp = this.config.loanSections[index];
        this.config.loanSections[index] = this.config.loanSections[index - 1];
        this.config.loanSections[index - 1] = tmp;
        this.reindexLoanSections();
        this.refreshRawJson();
    }

    handleMoveLoanSectionDown(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index >= this.config.loanSections.length - 1) return;
        const tmp = this.config.loanSections[index];
        this.config.loanSections[index] = this.config.loanSections[index + 1];
        this.config.loanSections[index + 1] = tmp;
        this.reindexLoanSections();
        this.refreshRawJson();
    }

    reindexLoanSections() {
        if (!Array.isArray(this.config.loanSections)) return;
        for (let i = 0; i < this.config.loanSections.length; i++) {
            this.config.loanSections[i].displayIndex = i + 1;
        }
    }

    handleLoanSectionChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const value = event.target.value;
        if (this.config.loanSections && this.config.loanSections[index]) {
            this.config.loanSections[index][field] = value;
        }
        this.refreshRawJson();
    }

    // =============================================================================
    // FIELD PICKER: INSTANT OPEN + ASYNC LOAD
    // =============================================================================
    handleOpenFieldPicker(event) {
        if (!this.config) return;

        const level = event.currentTarget.dataset.level || 'loan';
        const indexStr = event.currentTarget.dataset.index;
        const side = event.currentTarget.dataset.side;
        const index = indexStr !== undefined ? parseInt(indexStr, 10) : null;

        // Determine object and current fields
        let objectApiName = '';
        let currentFieldsCsv = '';
        let titleSuffix = '';

        if (level === 'productPackage') {
            objectApiName = this.config.productPackage?.objectApiName || '';
            currentFieldsCsv = this.config.productPackage?.fields || '';
            titleSuffix = 'Product Package';
        } else if (level === 'productPackageSection') {
            const sec = this.config.productPackageSections?.[index];
            if (!sec) return;
            objectApiName = sec.sectionType === 'related' && sec.childObjectApiName 
                ? sec.childObjectApiName 
                : this.config.productPackage?.objectApiName || '';
            currentFieldsCsv = sec.fields || '';
            titleSuffix = sec.label || 'PP Section';
        } else if (level === 'loanSection') {
            const sec = this.config.loanSections?.[index];
            if (!sec) return;
            objectApiName = this.config.loan?.objectApiName || '';
            currentFieldsCsv = sec.fields || '';
            titleSuffix = sec.label || 'Loan Section';
        } else if (level === 'loan') {
            objectApiName = this.config.loan?.objectApiName || '';
            currentFieldsCsv = this.config.loan?.fields || '';
            titleSuffix = 'Loan';
        } else if (level === 'level1') {
            const row = this.config.level1?.[index];
            if (!row) return;
            objectApiName = row.objectApiName || '';
            currentFieldsCsv = row.fields || '';
            titleSuffix = row.label || 'Level 1';
        } else if (level === 'level2' && side === 'junction') {
            const row = this.config.level2?.[index];
            if (!row) return;
            objectApiName = row.junctionObjectApiName || '';
            currentFieldsCsv = row.junctionFields || '';
            titleSuffix = (row.label || 'Level 2') + ' — Junction';
        } else if (level === 'level2' && side === 'target') {
            const row = this.config.level2?.[index];
            if (!row) return;
            objectApiName = row.targetObjectApiName || '';
            currentFieldsCsv = row.targetFields || '';
            titleSuffix = (row.label || 'Level 2') + ' — Target';
        } else if (level === 'level3' && side === 'parent') {
            const row = this.config.level3?.[index];
            if (!row) return;
            objectApiName = row.parentObjectApiName || '';
            currentFieldsCsv = row.parentFields || '';
            titleSuffix = (row.label || 'Level 3') + ' — Parent';
        } else if (level === 'level3' && side === 'nested') {
            const row = this.config.level3?.[index];
            if (!row) return;
            objectApiName = row.nestedChildObjectApiName || '';
            currentFieldsCsv = row.nestedChildFields || '';
            titleSuffix = (row.label || 'Level 3') + ' — Nested';
        } else if (level === 'childLoan') {
            const row = this.config.childLoans?.[index];
            if (!row) return;
            // Child loans use the loan object (they are still loans)
            objectApiName = this.config.loan?.objectApiName || '';
            currentFieldsCsv = row.fields || '';
            titleSuffix = (row.label || 'Child Loan') + ' Fields';
        } else if (level === 'childLoanLevel1') {
            // Parse clindex and l1index from the index string (format: "clindex-l1index")
            const clIndex = parseInt(event.currentTarget.dataset.clindex, 10);
            const l1Index = parseInt(event.currentTarget.dataset.l1index, 10);
            if (isNaN(clIndex) || isNaN(l1Index)) return;
            const childLoan = this.config.childLoans?.[clIndex];
            if (!childLoan) return;
            const l1Row = childLoan.level1?.[l1Index];
            if (!l1Row) return;
            objectApiName = l1Row.objectApiName || '';
            currentFieldsCsv = l1Row.fields || '';
            titleSuffix = (childLoan.label || 'Child Loan') + ' → ' + (l1Row.label || 'Level 1');
            // Store extra context for child loan level1
            this.fieldPickerContext = { level, index, clIndex, l1Index };
        } else if (level === 'level4' && side === 'pledge') {
            const row = this.config.level4?.[index];
            if (!row) return;
            objectApiName = row.pledgeObjectApiName || '';
            currentFieldsCsv = row.pledgeFields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Pledge';
        } else if (level === 'level4' && side === 'collateral') {
            const row = this.config.level4?.[index];
            if (!row) return;
            objectApiName = row.collateralObjectApiName || '';
            currentFieldsCsv = row.collateralFields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Collateral';
        } else if (level === 'level4' && side === 'owners') {
            const row = this.config.level4?.[index];
            if (!row || !row.owners) return;
            objectApiName = row.owners.objectApiName || '';
            currentFieldsCsv = row.owners.fields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Owners';
        } else if (level === 'level4' && side === 'groups') {
            const row = this.config.level4?.[index];
            if (!row || !row.groups) return;
            objectApiName = row.groups.objectApiName || '';
            currentFieldsCsv = row.groups.fields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Groups';
        } else if (level === 'level4' && side === 'groupsNested') {
            const row = this.config.level4?.[index];
            if (!row || !row.groups) return;
            objectApiName = row.groups.nestedChildObjectApiName || '';
            currentFieldsCsv = row.groups.nestedChildFields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Asset Junction';
        } else if (level === 'level4' && side === 'groupsAssetCollateral') {
            const row = this.config.level4?.[index];
            if (!row || !row.groups) return;
            // Asset Collateral is always LLC_BI__Collateral__c
            objectApiName = 'LLC_BI__Collateral__c';
            currentFieldsCsv = row.groups.nestedChildCollateralFields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Asset Collateral';
        } else if (level === 'level4' && side === 'groupsDeepNested') {
            const row = this.config.level4?.[index];
            if (!row || !row.groups) return;
            objectApiName = row.groups.deepNestedObjectApiName || '';
            currentFieldsCsv = row.groups.deepNestedFields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Asset Valuations';
        } else if (level === 'level4' && side === 'valuations') {
            const row = this.config.level4?.[index];
            if (!row || !row.valuations) return;
            objectApiName = row.valuations.objectApiName || '';
            currentFieldsCsv = row.valuations.fields || '';
            titleSuffix = (row.label || 'Level 4') + ' — Valuations';
        }

        if (!objectApiName) return;

        // INSTANT: Open modal immediately
        // Only set context if not already set (childLoanLevel1 sets it earlier with extra fields)
        if (!this.fieldPickerContext || this.fieldPickerContext.level !== 'childLoanLevel1') {
            this.fieldPickerContext = { level, index, side };
        }
        this.fieldPickerTitle = 'Configure Fields — ' + titleSuffix;
        this.fieldPickerSearchTerm = '';
        this.fieldPickerObjectName = objectApiName;
        this.fieldPickerFields = [];
        this.fieldPickerLookups = [];
        this.fieldPickerIsLoading = true;
        this.isFieldPickerOpen = true;

        // Parse selected fields
        const selectedApis = (currentFieldsCsv || '').split(',').map(s => s.trim()).filter(s => s);
        this.fieldPickerSelectedFields = this.buildSelectedFields(selectedApis);

        // ASYNC: Load fields in background
        this.loadFieldsForPicker(objectApiName, selectedApis);
    }

    async loadFieldsForPicker(objectApiName, selectedApis) {
        try {
            const allFields = await this.getFieldsWithCache(objectApiName);
            
            const directFields = [];
            const lookups = [];

            for (const f of allFields) {
                if (f.dataType === 'REFERENCE' && f.referenceTo) {
                    // Lookup field - add as expandable group
                    const relName = this.getRelationshipName(f.apiName);
                    lookups.push({
                        key: f.apiName,
                        label: f.label || f.apiName,
                        apiName: f.apiName,
                        relationshipName: relName,
                        relatedObject: f.referenceTo,
                        expanded: false,
                        isLoading: false,
                        fields: []
                    });
                } else {
                    directFields.push({ ...f, label: f.label || f.apiName });
                }
            }

            // Sort alphabetically
            directFields.sort((a, b) => (a.label || '').localeCompare(b.label || ''));
            lookups.sort((a, b) => (a.label || '').localeCompare(b.label || ''));

            this.fieldPickerFields = directFields;
            this.fieldPickerLookups = lookups;

            // Update selected field labels
            this.fieldPickerSelectedFields = this.buildSelectedFields(selectedApis, directFields);

        } catch (e) {
            // Field loading error handled silently; UI shows empty field list
        } finally {
            this.fieldPickerIsLoading = false;
        }
    }

    getRelationshipName(apiName) {
        if (apiName.endsWith('__c')) {
            return apiName.replace(/__c$/, '__r');
        } else if (apiName.endsWith('Id')) {
            return apiName.replace(/Id$/, '');
        }
        return apiName;
    }

    buildSelectedFields(selectedApis, directFields = []) {
        return this.withOrder(selectedApis.map(api => {
            let label = api;
            
            // Try to find label from direct fields
            const match = directFields.find(f => f.apiName === api);
            if (match) {
                label = match.label;
            } else if (api.includes('.')) {
                // Relationship path - format nicely
                label = api.split('.').join(' → ');
            }
            
            const override = this.getFieldOverride(this.fieldPickerContext, api);
            return {
                apiName: api,
                label,
                effectiveLabel: override?.label || label,
                hasOverride: !!(override?.label || override?.helpText)
            };
        }));
    }

    // Expand lookup and load its fields
    async handleExpandLookup(event) {
        event.stopPropagation();
        const key = event.currentTarget.dataset.key;
        const idx = this.fieldPickerLookups.findIndex(l => l.key === key);
        if (idx === -1) return;

        const lookup = this.fieldPickerLookups[idx];

        // Toggle collapse
        if (lookup.expanded) {
            this.fieldPickerLookups = this.fieldPickerLookups.map((l, i) =>
                i === idx ? { ...l, expanded: false } : l
            );
            return;
        }

        // Expand and load if needed
        if (lookup.fields.length === 0) {
            // Set loading
            this.fieldPickerLookups = this.fieldPickerLookups.map((l, i) =>
                i === idx ? { ...l, expanded: true, isLoading: true } : l
            );

            try {
                const fields = await this.getFieldsWithCache(lookup.relatedObject);
                const sortedFields = (fields || [])
                    .filter(f => f.dataType !== 'REFERENCE')
                    .sort((a, b) => (a.label || '').localeCompare(b.label || ''));

                this.fieldPickerLookups = this.fieldPickerLookups.map((l, i) =>
                    i === idx ? { ...l, isLoading: false, fields: sortedFields } : l
                );
            } catch (e) {
                this.fieldPickerLookups = this.fieldPickerLookups.map((l, i) =>
                    i === idx ? { ...l, isLoading: false } : l
                );
            }
        } else {
            // Already loaded - just expand
            this.fieldPickerLookups = this.fieldPickerLookups.map((l, i) =>
                i === idx ? { ...l, expanded: true } : l
            );
        }
    }

    handleCloseFieldPicker() {
        this.isFieldPickerOpen = false;
        this.fieldPickerContext = null;
        this.fieldPickerFields = [];
        this.fieldPickerLookups = [];
        this.fieldPickerSelectedFields = [];
        this.fieldPickerSearchTerm = '';
        this.fieldPickerIsLoading = false;
        this.fieldPickerObjectName = '';
    }

    withOrder(list) {
        return (list || []).map((item, i) => ({ ...item, order: i + 1 }));
    }

    // -----------------------------
    // FIELD PICKER: SEARCH (instant with native input)
    // -----------------------------
    handleFieldSearchInput(event) {
        this.fieldPickerSearchTerm = (event.target.value || '').toLowerCase();
    }

    handleFieldSearchChange(event) {
        this.fieldPickerSearchTerm = (event.target.value || '').toLowerCase();
    }

    handleAddFieldFromPicker(event) {
        const api = event.currentTarget.dataset.field;
        const label = event.currentTarget.dataset.label || api;
        if (!api) return;

        const already = (this.fieldPickerSelectedFields || []).find(f => f.apiName === api);
        if (already) return;

        const copy = (this.fieldPickerSelectedFields || []).slice();
        copy.push({
            apiName: api,
            label: label,
            effectiveLabel: label,
            hasOverride: false
        });

        this.fieldPickerSelectedFields = this.withOrder(copy);
    }

    /**
     * Add a field from an expanded lookup (includes relationship path)
     */
    handleAddLookupField(event) {
        const lookupKey = event.currentTarget.dataset.lookup;
        const fieldApi = event.currentTarget.dataset.field;
        const fieldLabel = event.currentTarget.dataset.label || fieldApi;
        
        if (!lookupKey || !fieldApi) return;

        // Find the lookup to get the relationship name
        const lookup = this.fieldPickerLookups.find(l => l.key === lookupKey);
        if (!lookup) return;

        // Construct the full API path (e.g., "LLC_BI__Account__r.Name")
        const fullApiPath = `${lookup.relationshipName}.${fieldApi}`;
        const fullLabel = `${lookup.label} → ${fieldLabel}`;

        const already = (this.fieldPickerSelectedFields || []).find(f => f.apiName === fullApiPath);
        if (already) return;

        const copy = (this.fieldPickerSelectedFields || []).slice();
        copy.push({
            apiName: fullApiPath,
            label: fullLabel,
            effectiveLabel: fullLabel,
            hasOverride: false
        });

        this.fieldPickerSelectedFields = this.withOrder(copy);
    }

    handleFieldPickerRemove(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index)) return;

        const next = (this.fieldPickerSelectedFields || []).slice();
        if (index < 0 || index >= next.length) return;
        next.splice(index, 1);
        this.fieldPickerSelectedFields = this.withOrder(next);
    }

    handleFieldPickerMoveUp(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index <= 0) return;

        const next = (this.fieldPickerSelectedFields || []).slice();
        const tmp = next[index - 1];
        next[index - 1] = next[index];
        next[index] = tmp;
        this.fieldPickerSelectedFields = this.withOrder(next);
    }

    handleFieldPickerMoveDown(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(index) || index >= (this.fieldPickerSelectedFields || []).length - 1) return;

        const next = (this.fieldPickerSelectedFields || []).slice();
        const tmp = next[index + 1];
        next[index + 1] = next[index];
        next[index] = tmp;
        this.fieldPickerSelectedFields = this.withOrder(next);
    }

    handleApplyFieldPicker() {
        if (!this.fieldPickerContext || !this.config) {
            this.handleCloseFieldPicker();
            return;
        }

        const { level, index, side } = this.fieldPickerContext;
        const csv = (this.fieldPickerSelectedFields || []).map(f => f.apiName).join(',');

        if (level === 'productPackage') {
            if (!this.config.productPackage) this.config.productPackage = {};
            this.config.productPackage.fields = csv;
        } else if (level === 'productPackageSection') {
            if (this.config.productPackageSections?.[index]) {
                this.config.productPackageSections[index].fields = csv;
            }
        } else if (level === 'loanSection') {
            if (this.config.loanSections?.[index]) {
                this.config.loanSections[index].fields = csv;
            }
        } else if (level === 'loan') {
            if (!this.config.loan) this.config.loan = {};
            this.config.loan.fields = csv;
        } else if (level === 'level1') {
            if (this.config.level1?.[index]) {
                this.config.level1[index].fields = csv;
            }
        } else if (level === 'level2') {
            if (this.config.level2?.[index]) {
                if (side === 'junction') this.config.level2[index].junctionFields = csv;
                else if (side === 'target') this.config.level2[index].targetFields = csv;
            }
        } else if (level === 'level3') {
            if (this.config.level3?.[index]) {
                if (side === 'parent') this.config.level3[index].parentFields = csv;
                else if (side === 'nested') this.config.level3[index].nestedChildFields = csv;
            }
        } else if (level === 'childLoan') {
            if (this.config.childLoans?.[index]) {
                this.config.childLoans[index].fields = csv;
            }
        } else if (level === 'childLoanLevel1') {
            const { clIndex, l1Index } = this.fieldPickerContext;
            if (this.config.childLoans?.[clIndex]?.level1?.[l1Index]) {
                this.config.childLoans[clIndex].level1[l1Index].fields = csv;
            }
        } else if (level === 'level4') {
            const row = this.config.level4?.[index];
            if (row) {
                if (side === 'pledge') {
                    row.pledgeFields = csv;
                } else if (side === 'collateral') {
                    row.collateralFields = csv;
                } else if (side === 'owners' && row.owners) {
                    row.owners.fields = csv;
                } else if (side === 'groups' && row.groups) {
                    row.groups.fields = csv;
                } else if (side === 'groupsNested' && row.groups) {
                    row.groups.nestedChildFields = csv;
                } else if (side === 'groupsAssetCollateral' && row.groups) {
                    row.groups.nestedChildCollateralFields = csv;
                } else if (side === 'groupsDeepNested' && row.groups) {
                    row.groups.deepNestedFields = csv;
                } else if (side === 'valuations' && row.valuations) {
                    row.valuations.fields = csv;
                }
            }
        }

        this.refreshRawJson();
        this.handleCloseFieldPicker();
    }

    // =============================================================================
    // FIELD DETAIL (override) MODAL
    // =============================================================================
    handleOpenFieldDetail(event) {
        const idx = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(idx)) return;
        if (!this.fieldPickerSelectedFields?.[idx]) return;

        const field = this.fieldPickerSelectedFields[idx];
        const ctx = this.fieldPickerContext;
        const override = this.getFieldOverride(ctx, field.apiName);

        this.fieldDetailContext = { ...ctx, fieldIndex: idx };
        this.fieldDetailApiName = field.apiName;
        this.fieldDetailDefaultLabel = field.label;
        this.fieldDetailLabel = override?.label || '';
        this.fieldDetailHelpText = override?.helpText || '';
        this.fieldDetailTitle = 'Field Display Settings';
        this.isFieldDetailOpen = true;
    }

    handleCloseFieldDetail() {
        this.isFieldDetailOpen = false;
        this.fieldDetailContext = null;
    }

    handleFieldDetailLabelChange(event) {
        this.fieldDetailLabel = event.target.value || '';
    }

    handleFieldDetailHelpChange(event) {
        this.fieldDetailHelpText = event.target.value || '';
    }

    handleApplyFieldDetail() {
        if (!this.fieldDetailContext) {
            this.handleCloseFieldDetail();
            return;
        }

        const ctx = this.fieldDetailContext;
        const apiName = this.fieldDetailApiName;

        const hasData = (this.fieldDetailLabel || '').trim() || (this.fieldDetailHelpText || '').trim();

        if (hasData) {
            this.setFieldOverride(ctx, apiName, {
                label: (this.fieldDetailLabel || '').trim() || null,
                helpText: (this.fieldDetailHelpText || '').trim() || null
            });
        } else {
            this.clearFieldOverride(ctx, apiName);
        }

        // Update selected field display
        const idx = ctx.fieldIndex;
        if (this.fieldPickerSelectedFields?.[idx]) {
            const copy = [...this.fieldPickerSelectedFields];
            const f = copy[idx];
            const effectiveLabel = (this.fieldDetailLabel || '').trim() || f.label;
            const hasOverride = !!((this.fieldDetailLabel || '').trim() || (this.fieldDetailHelpText || '').trim());
            copy[idx] = { ...f, effectiveLabel, hasOverride };
            this.fieldPickerSelectedFields = copy;
        }

        this.refreshRawJson();
        this.handleCloseFieldDetail();
    }

    getFieldOverride(ctx, apiName) {
        if (!this.config || !ctx || !apiName) return null;

        if (ctx.level === 'productPackage') {
            return this.config.productPackage?.fieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'productPackageSection') {
            return this.config.productPackageSections?.[ctx.index]?.fieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'loanSection') {
            return this.config.loanSections?.[ctx.index]?.fieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'loan') {
            return this.config.loan?.fieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'level1') {
            return this.config.level1?.[ctx.index]?.fieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'level2') {
            const row = this.config.level2?.[ctx.index];
            if (!row) return null;
            if (ctx.side === 'junction') return row.junctionFieldOverrides?.[apiName] || null;
            if (ctx.side === 'target') return row.targetFieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'level3') {
            const row = this.config.level3?.[ctx.index];
            if (!row) return null;
            if (ctx.side === 'parent') return row.parentFieldOverrides?.[apiName] || null;
            if (ctx.side === 'nested') return row.nestedChildFieldOverrides?.[apiName] || null;
        }
        if (ctx.level === 'level4') {
            const row = this.config.level4?.[ctx.index];
            if (!row) return null;
            if (ctx.side === 'pledge') return row.pledgeFieldOverrides?.[apiName] || null;
            if (ctx.side === 'collateral') return row.collateralFieldOverrides?.[apiName] || null;
            if (ctx.side === 'owners') return row.owners?.fieldOverrides?.[apiName] || null;
            if (ctx.side === 'groups') return row.groups?.fieldOverrides?.[apiName] || null;
            if (ctx.side === 'groupsNested') return row.groups?.nestedFieldOverrides?.[apiName] || null;
            if (ctx.side === 'groupsAssetCollateral') return row.groups?.nestedChildCollateralFieldOverrides?.[apiName] || null;
            if (ctx.side === 'groupsDeepNested') return row.groups?.deepNestedFieldOverrides?.[apiName] || null;
            if (ctx.side === 'valuations') return row.valuations?.fieldOverrides?.[apiName] || null;
        }
        return null;
    }

    setFieldOverride(ctx, apiName, override) {
        if (!this.config || !ctx || !apiName) return;

        const ensureMap = (obj, key) => {
            if (!obj[key]) obj[key] = {};
        };

        if (ctx.level === 'productPackage') {
            ensureMap(this.config.productPackage, 'fieldOverrides');
            this.config.productPackage.fieldOverrides[apiName] = override;
        } else if (ctx.level === 'productPackageSection') {
            const sec = this.config.productPackageSections?.[ctx.index];
            if (sec) {
                ensureMap(sec, 'fieldOverrides');
                sec.fieldOverrides[apiName] = override;
            }
        } else if (ctx.level === 'loanSection') {
            const sec = this.config.loanSections?.[ctx.index];
            if (sec) {
                ensureMap(sec, 'fieldOverrides');
                sec.fieldOverrides[apiName] = override;
            }
        } else if (ctx.level === 'loan') {
            ensureMap(this.config.loan, 'fieldOverrides');
            this.config.loan.fieldOverrides[apiName] = override;
        } else if (ctx.level === 'level1') {
            const row = this.config.level1?.[ctx.index];
            if (row) {
                ensureMap(row, 'fieldOverrides');
                row.fieldOverrides[apiName] = override;
            }
        } else if (ctx.level === 'level2') {
            const row = this.config.level2?.[ctx.index];
            if (row) {
                if (ctx.side === 'junction') {
                    ensureMap(row, 'junctionFieldOverrides');
                    row.junctionFieldOverrides[apiName] = override;
                } else if (ctx.side === 'target') {
                    ensureMap(row, 'targetFieldOverrides');
                    row.targetFieldOverrides[apiName] = override;
                }
            }
        } else if (ctx.level === 'level3') {
            const row = this.config.level3?.[ctx.index];
            if (row) {
                if (ctx.side === 'parent') {
                    ensureMap(row, 'parentFieldOverrides');
                    row.parentFieldOverrides[apiName] = override;
                } else if (ctx.side === 'nested') {
                    ensureMap(row, 'nestedChildFieldOverrides');
                    row.nestedChildFieldOverrides[apiName] = override;
                }
            }
        } else if (ctx.level === 'level4') {
            const row = this.config.level4?.[ctx.index];
            if (row) {
                if (ctx.side === 'pledge') {
                    ensureMap(row, 'pledgeFieldOverrides');
                    row.pledgeFieldOverrides[apiName] = override;
                } else if (ctx.side === 'collateral') {
                    ensureMap(row, 'collateralFieldOverrides');
                    row.collateralFieldOverrides[apiName] = override;
                } else if (ctx.side === 'owners' && row.owners) {
                    ensureMap(row.owners, 'fieldOverrides');
                    row.owners.fieldOverrides[apiName] = override;
                } else if (ctx.side === 'groups' && row.groups) {
                    ensureMap(row.groups, 'fieldOverrides');
                    row.groups.fieldOverrides[apiName] = override;
                } else if (ctx.side === 'groupsNested' && row.groups) {
                    ensureMap(row.groups, 'nestedFieldOverrides');
                    row.groups.nestedFieldOverrides[apiName] = override;
                } else if (ctx.side === 'groupsAssetCollateral' && row.groups) {
                    ensureMap(row.groups, 'nestedChildCollateralFieldOverrides');
                    row.groups.nestedChildCollateralFieldOverrides[apiName] = override;
                } else if (ctx.side === 'groupsDeepNested' && row.groups) {
                    ensureMap(row.groups, 'deepNestedFieldOverrides');
                    row.groups.deepNestedFieldOverrides[apiName] = override;
                } else if (ctx.side === 'valuations' && row.valuations) {
                    ensureMap(row.valuations, 'fieldOverrides');
                    row.valuations.fieldOverrides[apiName] = override;
                }
            }
        }
    }

    clearFieldOverride(ctx, apiName) {
        if (!this.config || !ctx || !apiName) return;

        const deleteKey = (map) => {
            if (map && map[apiName]) delete map[apiName];
        };

        if (ctx.level === 'productPackage') {
            deleteKey(this.config.productPackage?.fieldOverrides);
        } else if (ctx.level === 'productPackageSection') {
            deleteKey(this.config.productPackageSections?.[ctx.index]?.fieldOverrides);
        } else if (ctx.level === 'loanSection') {
            deleteKey(this.config.loanSections?.[ctx.index]?.fieldOverrides);
        } else if (ctx.level === 'loan') {
            deleteKey(this.config.loan?.fieldOverrides);
        } else if (ctx.level === 'level1') {
            deleteKey(this.config.level1?.[ctx.index]?.fieldOverrides);
        } else if (ctx.level === 'level2') {
            const row = this.config.level2?.[ctx.index];
            if (ctx.side === 'junction') deleteKey(row?.junctionFieldOverrides);
            else if (ctx.side === 'target') deleteKey(row?.targetFieldOverrides);
        } else if (ctx.level === 'level3') {
            const row = this.config.level3?.[ctx.index];
            if (ctx.side === 'parent') deleteKey(row?.parentFieldOverrides);
            else if (ctx.side === 'nested') deleteKey(row?.nestedChildFieldOverrides);
        } else if (ctx.level === 'level4') {
            const row = this.config.level4?.[ctx.index];
            if (ctx.side === 'pledge') deleteKey(row?.pledgeFieldOverrides);
            else if (ctx.side === 'collateral') deleteKey(row?.collateralFieldOverrides);
            else if (ctx.side === 'owners') deleteKey(row?.owners?.fieldOverrides);
            else if (ctx.side === 'groups') deleteKey(row?.groups?.fieldOverrides);
            else if (ctx.side === 'groupsNested') deleteKey(row?.groups?.nestedFieldOverrides);
            else if (ctx.side === 'groupsAssetCollateral') deleteKey(row?.groups?.nestedChildCollateralFieldOverrides);
            else if (ctx.side === 'groupsDeepNested') deleteKey(row?.groups?.deepNestedFieldOverrides);
            else if (ctx.side === 'valuations') deleteKey(row?.valuations?.fieldOverrides);
        }
    }

    // =============================================================================
    // CONDITION MODAL: INSTANT OPEN + ASYNC LOAD
    // =============================================================================
    handleOpenConditionModal(event) {
        if (!this.config) return;

        const level = event.currentTarget.dataset.level;
        const indexStr = event.currentTarget.dataset.index;
        const filterType = event.currentTarget.dataset.filterType || 'sectionVisibility';
        const index = indexStr !== undefined ? parseInt(indexStr, 10) : null;

        this.conditionContext = { level, index, filterType };
        this.conditionModalMode = filterType;

        let sectionVisibilityRules = this.getEmptyFilterRules();
        let recordFilterRules = this.getEmptyFilterRules();
        let hasRecordFilter = false;
        let titleLabel = '';
        let objectApiName = '';

        // Determine object and rules based on level
        if (level === 'productPackage') {
            const cfg = this.config.productPackage;
            if (!cfg) return;
            sectionVisibilityRules = cfg.sectionVisibility || this.getEmptyFilterRules();
            titleLabel = 'Product Package';
            objectApiName = cfg.objectApiName || '';
        } else if (level === 'loan') {
            const cfg = this.config.loan;
            if (!cfg) return;
            sectionVisibilityRules = cfg.sectionVisibility || this.getEmptyFilterRules();
            titleLabel = 'Loan';
            objectApiName = cfg.objectApiName || '';
        } else if (level === 'loanSection') {
            const sec = this.config.loanSections?.[index];
            if (!sec) return;
            sectionVisibilityRules = sec.sectionVisibility || this.getEmptyFilterRules();
            titleLabel = sec.label || 'Loan Section';
            objectApiName = this.config.loan?.objectApiName || '';
        } else if (level === 'productPackageSection') {
            const sec = this.config.productPackageSections?.[index];
            if (!sec) return;
            sectionVisibilityRules = sec.sectionVisibility || this.getEmptyFilterRules();
            recordFilterRules = sec.recordFilter || this.getEmptyFilterRules();
            titleLabel = sec.label || 'PP Section';
            hasRecordFilter = sec.sectionType === 'related';
            objectApiName = filterType === 'recordFilter' && sec.childObjectApiName 
                ? sec.childObjectApiName 
                : this.config.productPackage?.objectApiName || '';
        } else if (level === 'level1') {
            const row = this.config.level1?.[index];
            if (!row) return;
            sectionVisibilityRules = row.sectionVisibility || this.getEmptyFilterRules();
            recordFilterRules = row.recordFilter || this.getEmptyFilterRules();
            titleLabel = row.label || 'Level 1';
            hasRecordFilter = true;
            objectApiName = filterType === 'recordFilter' && row.objectApiName 
                ? row.objectApiName 
                : this.config.loan?.objectApiName || '';
        } else if (level === 'level2') {
            const row = this.config.level2?.[index];
            if (!row) return;
            sectionVisibilityRules = row.sectionVisibility || this.getEmptyFilterRules();
            recordFilterRules = row.recordFilter || this.getEmptyFilterRules();
            titleLabel = row.label || 'Level 2';
            hasRecordFilter = true;
            objectApiName = filterType === 'recordFilter' 
                ? row.targetObjectApiName || row.junctionObjectApiName || ''
                : this.config.loan?.objectApiName || '';
        } else if (level === 'level3') {
            const row = this.config.level3?.[index];
            if (!row) return;
            sectionVisibilityRules = row.sectionVisibility || this.getEmptyFilterRules();
            recordFilterRules = row.recordFilter || this.getEmptyFilterRules();
            titleLabel = row.label || 'Level 3';
            hasRecordFilter = true;
            objectApiName = filterType === 'recordFilter'
                ? row.nestedChildObjectApiName || row.parentObjectApiName || ''
                : this.config.loan?.objectApiName || '';
        } else if (level === 'childLoan') {
            const row = this.config.childLoans?.[index];
            if (!row) return;
            sectionVisibilityRules = row.sectionVisibility || this.getEmptyFilterRules();
            recordFilterRules = row.recordFilter || this.getEmptyFilterRules();
            titleLabel = row.label || 'Child Loan';
            hasRecordFilter = true;
            // Child loans are still Loan objects, so use loan objectApiName
            objectApiName = this.config.loan?.objectApiName || '';
        } else if (level === 'level4') {
            const row = this.config.level4?.[index];
            if (!row) return;
            sectionVisibilityRules = row.sectionVisibility || this.getEmptyFilterRules();
            recordFilterRules = row.recordFilter || this.getEmptyFilterRules();
            titleLabel = row.label || 'Level 4 (Collateral)';
            hasRecordFilter = true;
            // For sectionVisibility, use loan object; for recordFilter, use pledge or collateral
            objectApiName = filterType === 'recordFilter'
                ? row.collateralObjectApiName || row.pledgeObjectApiName || ''
                : this.config.loan?.objectApiName || '';
        }

        if (!objectApiName) return;

        // Setup state - INSTANT
        this.conditionModalTitle = `Visibility & Filters — ${titleLabel}`;
        this.conditionModalHasRecordFilter = hasRecordFilter;
        this.conditionObjectName = objectApiName;

        this.sectionVisibilityRows = this.normalizeConditionRows(sectionVisibilityRules.conditions);
        this.sectionVisibilityLogicMode = sectionVisibilityRules.logicType || 'ALL';
        this.sectionVisibilityLogicExpression = sectionVisibilityRules.logicExpression || '';

        this.recordFilterRows = this.normalizeConditionRows(recordFilterRules.conditions);
        this.recordFilterLogicMode = recordFilterRules.logicType || 'ALL';
        this.recordFilterLogicExpression = recordFilterRules.logicExpression || '';

        this.activeConditionIndex = 0;
        this.conditionFieldSearchTerm = '';
        this.conditionFields = [];
        this.conditionLookups = [];

        // Open modal IMMEDIATELY
        this.isConditionModalOpen = true;
        this.conditionIsLoading = true;

        // Load fields asynchronously
        this.loadFieldsForConditionModal(objectApiName);
    }

    async loadFieldsForConditionModal(objectApiName) {
        try {
            const allFields = await this.getFieldsWithCache(objectApiName);
            
            const directFields = [];
            const lookups = [];

            for (const f of allFields) {
                if (f.dataType === 'REFERENCE' && f.referenceTo) {
                    const relName = this.getRelationshipName(f.apiName);
                    lookups.push({
                        key: f.apiName,
                        label: f.label || f.apiName,
                        apiName: f.apiName,
                        relationshipName: relName,
                        relatedObject: f.referenceTo,
                        expanded: false,
                        isLoading: false,
                        fields: []
                    });
                } else {
                    directFields.push({ ...f, label: f.label || f.apiName });
                }
            }

            directFields.sort((a, b) => (a.label || '').localeCompare(b.label || ''));
            lookups.sort((a, b) => (a.label || '').localeCompare(b.label || ''));

            this.conditionFields = directFields;
            this.conditionLookups = lookups;

        } catch (e) {
            // Condition field loading error handled silently; UI shows empty field list
        } finally {
            this.conditionIsLoading = false;
        }
    }

    // Expand condition lookup and load fields
    async handleExpandConditionLookup(event) {
        event.stopPropagation();
        const key = event.currentTarget.dataset.key;
        const idx = this.conditionLookups.findIndex(l => l.key === key);
        if (idx === -1) return;

        const lookup = this.conditionLookups[idx];

        if (lookup.expanded) {
            this.conditionLookups = this.conditionLookups.map((l, i) =>
                i === idx ? { ...l, expanded: false } : l
            );
            return;
        }

        if (lookup.fields.length === 0) {
            this.conditionLookups = this.conditionLookups.map((l, i) =>
                i === idx ? { ...l, expanded: true, isLoading: true } : l
            );

            try {
                const fields = await this.getFieldsWithCache(lookup.relatedObject);
                const sortedFields = (fields || [])
                    .filter(f => f.dataType !== 'REFERENCE')
                    .sort((a, b) => (a.label || '').localeCompare(b.label || ''));

                this.conditionLookups = this.conditionLookups.map((l, i) =>
                    i === idx ? { ...l, isLoading: false, fields: sortedFields } : l
                );
            } catch (e) {
                this.conditionLookups = this.conditionLookups.map((l, i) =>
                    i === idx ? { ...l, isLoading: false } : l
                );
            }
        } else {
            this.conditionLookups = this.conditionLookups.map((l, i) =>
                i === idx ? { ...l, expanded: true } : l
            );
        }
    }

    // Select field from lookup for condition
    handleSelectConditionLookupField(event) {
        const lookupKey = event.currentTarget.dataset.lookup;
        const fieldApi = event.currentTarget.dataset.api;
        const fieldLabel = event.currentTarget.dataset.label || fieldApi;
        const dataType = event.currentTarget.dataset.datatype || 'STRING';
        
        if (!lookupKey || !fieldApi) return;

        const lookup = this.conditionLookups.find(l => l.key === lookupKey);
        if (!lookup) return;

        const fullPath = `${lookup.relationshipName}.${fieldApi}`;
        const fullLabel = `${lookup.label} → ${fieldLabel}`;

        this.assignFieldToActiveConditionRow(fullPath, fullLabel, dataType);
    }

    normalizeConditionRows(conditions) {
        const rows = (conditions || []).map((c, idx) => ({
            id: c.id || (idx + 1),
            fieldPath: c.fieldPath || '',
            fieldLabel: c.fieldLabel || c.fieldPath || '',
            operator: c.operator || 'EQUAL',
            value: c.value || '',
            dataType: c.dataType || 'STRING'
        }));

        if (rows.length === 0) {
            rows.push({
                id: 1,
                fieldPath: '',
                fieldLabel: '',
                operator: 'EQUAL',
                value: '',
                dataType: 'STRING'
            });
        }

        return rows;
    }

    handleCloseConditionModal() {
        this.isConditionModalOpen = false;
        this.conditionContext = null;
        this.sectionVisibilityRows = [];
        this.sectionVisibilityLogicMode = 'ALL';
        this.sectionVisibilityLogicExpression = '';
        this.recordFilterRows = [];
        this.recordFilterLogicMode = 'ALL';
        this.recordFilterLogicExpression = '';
        this.conditionFields = [];
        this.conditionLookups = [];
        this.conditionFieldSearchTerm = '';
        this.activeConditionIndex = 0;
        this.conditionModalMode = 'sectionVisibility';
        this.conditionIsLoading = false;
        this.conditionObjectName = '';
    }

    handleConditionModeChange(event) {
        const newMode = event.currentTarget.dataset.mode;
        if (newMode === this.conditionModalMode) return;
        
        this.conditionModalMode = newMode;
        this.activeConditionIndex = 0;
        this.conditionFieldSearchTerm = '';
        this.conditionFields = [];
        this.conditionLookups = [];
        this.conditionIsLoading = true;

        // Reload fields for the new mode's object
        let objectApiName = '';
        const ctx = this.conditionContext;
        
        if (ctx.level === 'productPackageSection') {
            const sec = this.config.productPackageSections?.[ctx.index];
            objectApiName = newMode === 'recordFilter' && sec?.childObjectApiName 
                ? sec.childObjectApiName 
                : this.config.productPackage?.objectApiName || '';
        } else if (ctx.level === 'level1') {
            const row = this.config.level1?.[ctx.index];
            objectApiName = newMode === 'recordFilter' && row?.objectApiName 
                ? row.objectApiName 
                : this.config.loan?.objectApiName || '';
        } else if (ctx.level === 'level2') {
            const row = this.config.level2?.[ctx.index];
            objectApiName = newMode === 'recordFilter' 
                ? row?.targetObjectApiName || row?.junctionObjectApiName || ''
                : this.config.loan?.objectApiName || '';
        } else if (ctx.level === 'level3') {
            const row = this.config.level3?.[ctx.index];
            objectApiName = newMode === 'recordFilter'
                ? row?.nestedChildObjectApiName || row?.parentObjectApiName || ''
                : this.config.loan?.objectApiName || '';
        } else if (ctx.level === 'childLoan') {
            // Child loans are Loan objects
            objectApiName = this.config.loan?.objectApiName || '';
        } else if (ctx.level === 'level4') {
            const row = this.config.level4?.[ctx.index];
            objectApiName = newMode === 'recordFilter'
                ? row?.collateralObjectApiName || row?.pledgeObjectApiName || ''
                : this.config.loan?.objectApiName || '';
        }

        if (objectApiName) {
            this.conditionObjectName = objectApiName;
            this.loadFieldsForConditionModal(objectApiName);
        } else {
            this.conditionIsLoading = false;
        }
    }

    handleAddConditionRow() {
        const isVisibility = this.conditionModalMode === 'sectionVisibility';
        const rows = isVisibility ? this.sectionVisibilityRows : this.recordFilterRows;

        const next = (rows || []).slice();
        const id = next.length + 1;
        next.push({
            id,
            fieldPath: '',
            fieldLabel: '',
            operator: 'EQUAL',
            value: '',
            dataType: 'STRING'
        });

        if (isVisibility) {
            this.sectionVisibilityRows = next;
        } else {
            this.recordFilterRows = next;
        }
        this.activeConditionIndex = next.length - 1;
    }

    handleRemoveConditionRow(event) {
        const idx = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(idx)) return;

        const isVisibility = this.conditionModalMode === 'sectionVisibility';
        let rows = isVisibility ? this.sectionVisibilityRows : this.recordFilterRows;

        let next = (rows || []).slice();
        if (idx < 0 || idx >= next.length) return;
        next.splice(idx, 1);

        next = next.map((row, i) => ({ ...row, id: i + 1 }));

        if (isVisibility) {
            this.sectionVisibilityRows = next;
        } else {
            this.recordFilterRows = next;
        }
        this.activeConditionIndex = next.length > 0 ? Math.min(idx, next.length - 1) : 0;
    }

    handleActivateConditionRow(event) {
        const idx = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(idx)) return;
        this.activeConditionIndex = idx;
    }

    handleConditionOperatorChange(event) {
        const idx = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(idx)) return;
        const value = event.detail?.value || event.target.value;

        const isVisibility = this.conditionModalMode === 'sectionVisibility';
        const rows = isVisibility ? this.sectionVisibilityRows : this.recordFilterRows;

        const next = (rows || []).slice();
        if (!next[idx]) return;
        next[idx] = { ...next[idx], operator: value };

        if (isVisibility) {
            this.sectionVisibilityRows = next;
        } else {
            this.recordFilterRows = next;
        }
    }

    handleConditionValueChange(event) {
        const idx = parseInt(event.currentTarget.dataset.index, 10);
        if (isNaN(idx)) return;
        const value = event.detail?.value || event.target.value;

        const isVisibility = this.conditionModalMode === 'sectionVisibility';
        const rows = isVisibility ? this.sectionVisibilityRows : this.recordFilterRows;

        const next = (rows || []).slice();
        if (!next[idx]) return;
        next[idx] = { ...next[idx], value };

        if (isVisibility) {
            this.sectionVisibilityRows = next;
        } else {
            this.recordFilterRows = next;
        }
    }

    handleConditionFieldSearchInput(event) {
        this.conditionFieldSearchTerm = (event.target.value || '').toLowerCase();
    }

    handleConditionFieldSearchChange(event) {
        this.conditionFieldSearchTerm = (event.target.value || '').toLowerCase();
    }

    handleSelectConditionField(event) {
        const apiName = event.currentTarget.dataset.api;
        const label = event.currentTarget.dataset.label;
        const dataType = event.currentTarget.dataset.datatype || 'STRING';

        if (!apiName) return;
        this.assignFieldToActiveConditionRow(apiName, label, dataType);
    }

    assignFieldToActiveConditionRow(fieldPath, fieldLabel, dataType) {
        const isVisibility = this.conditionModalMode === 'sectionVisibility';
        const rows = isVisibility ? this.sectionVisibilityRows : this.recordFilterRows;

        if (rows.length === 0) return;

        const idx = this.activeConditionIndex || 0;
        const next = (rows || []).slice();
        if (!next[idx]) return;

        next[idx] = {
            ...next[idx],
            fieldPath,
            fieldLabel,
            dataType
        };

        if (isVisibility) {
            this.sectionVisibilityRows = next;
        } else {
            this.recordFilterRows = next;
        }
    }

    handleConditionLogicModeChange(event) {
        const value = event.detail.value;
        const isVisibility = this.conditionModalMode === 'sectionVisibility';

        if (isVisibility) {
            this.sectionVisibilityLogicMode = value;
        } else {
            this.recordFilterLogicMode = value;
        }
    }

    handleConditionLogicExpressionChange(event) {
        const value = event.target.value || '';
        const isVisibility = this.conditionModalMode === 'sectionVisibility';

        if (isVisibility) {
            this.sectionVisibilityLogicExpression = value;
        } else {
            this.recordFilterLogicExpression = value;
        }
    }

    handleApplyConditionModal() {
        if (!this.conditionContext || !this.config) {
            this.handleCloseConditionModal();
            return;
        }

        const sectionVisibilityRules = this.buildRulesFromRows(
            this.sectionVisibilityRows,
            this.sectionVisibilityLogicMode,
            this.sectionVisibilityLogicExpression
        );

        const recordFilterRules = this.buildRulesFromRows(
            this.recordFilterRows,
            this.recordFilterLogicMode,
            this.recordFilterLogicExpression
        );

        const { level, index } = this.conditionContext;

        if (level === 'productPackage') {
            if (!this.config.productPackage) this.config.productPackage = {};
            this.config.productPackage.sectionVisibility = sectionVisibilityRules;
        } else if (level === 'loan') {
            if (!this.config.loan) this.config.loan = {};
            this.config.loan.sectionVisibility = sectionVisibilityRules;
        } else if (level === 'loanSection') {
            if (this.config.loanSections?.[index]) {
                this.config.loanSections[index].sectionVisibility = sectionVisibilityRules;
            }
        } else if (level === 'productPackageSection') {
            if (this.config.productPackageSections?.[index]) {
                this.config.productPackageSections[index].sectionVisibility = sectionVisibilityRules;
                this.config.productPackageSections[index].recordFilter = recordFilterRules;
            }
        } else if (level === 'level1') {
            if (this.config.level1?.[index]) {
                this.config.level1[index].sectionVisibility = sectionVisibilityRules;
                this.config.level1[index].recordFilter = recordFilterRules;
            }
        } else if (level === 'level2') {
            if (this.config.level2?.[index]) {
                this.config.level2[index].sectionVisibility = sectionVisibilityRules;
                this.config.level2[index].recordFilter = recordFilterRules;
            }
        } else if (level === 'level3') {
            if (this.config.level3?.[index]) {
                this.config.level3[index].sectionVisibility = sectionVisibilityRules;
                this.config.level3[index].recordFilter = recordFilterRules;
            }
        } else if (level === 'childLoan') {
            if (this.config.childLoans?.[index]) {
                this.config.childLoans[index].sectionVisibility = sectionVisibilityRules;
                this.config.childLoans[index].recordFilter = recordFilterRules;
            }
        } else if (level === 'level4') {
            if (this.config.level4?.[index]) {
                this.config.level4[index].sectionVisibility = sectionVisibilityRules;
                this.config.level4[index].recordFilter = recordFilterRules;
            }
        }

        this.refreshRawJson();
        this.handleCloseConditionModal();
    }

    buildRulesFromRows(rows, logicMode, logicExpression) {
        const cleanRows = (rows || [])
            .filter(r => r.fieldPath)
            .map((r, idx) => ({
                id: idx + 1,
                fieldPath: r.fieldPath,
                fieldLabel: r.fieldLabel,
                operator: r.operator || 'EQUAL',
                value: r.value || '',
                dataType: r.dataType || 'STRING'
            }));

        return {
            conditions: cleanRows,
            logicType: logicMode || 'ALL',
            logicExpression: logicMode === 'CUSTOM' ? (logicExpression || '') : ''
        };
    }

    // -----------------------------
    // TAB HANDLING
    // -----------------------------
    handleTabClick(event) {
        const tab = event.currentTarget.dataset.tab;
        if (tab) {
            this.activeTab = tab;
        }
    }

    // -----------------------------
    // SAVE
    // -----------------------------
    handleSave() {
        if (!this.config) return;
        this.isSaving = true;

        // Split config: level3, level4, childLoans go to configJson2
        const mainConfig = { ...this.config };
        const extConfig = {};

        // Move level3, level4, childLoans to extension config
        if (mainConfig.level3 && mainConfig.level3.length > 0) {
            extConfig.level3 = mainConfig.level3;
            mainConfig.level3 = [];
        }
        if (mainConfig.level4 && mainConfig.level4.length > 0) {
            extConfig.level4 = mainConfig.level4;
            mainConfig.level4 = [];
        }
        if (mainConfig.childLoans && mainConfig.childLoans.length > 0) {
            extConfig.childLoans = mainConfig.childLoans;
            mainConfig.childLoans = [];
        }

        const configJson = JSON.stringify(mainConfig);
        const configJson2 = Object.keys(extConfig).length > 0 ? JSON.stringify(extConfig) : null;

        saveConfigWithExtension({ configJson, configJson2 })
            .then(() => {
                this.isSaving = false;
                this.refreshRawJson();

                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'ChangeView configuration',
                        message: 'Configuration saved successfully.',
                        variant: 'success',
                        mode: 'dismissable'
                    })
                );
            })
            .catch((error) => {
                this.isSaving = false;
                // Don't set loadError here - it hides the config form and shows wrong message

                let message = 'Unknown error';
                if (error?.body?.message) {
                    message = error.body.message;
                } else if (error?.message) {
                    message = error.message;
                } else if (typeof error === 'string') {
                    message = error;
                }

                // Check for common issues
                const mainLength = configJson.length;
                const extLength = configJson2 ? configJson2.length : 0;
                if (mainLength > 30000) {
                    message += ` (Main config size: ${mainLength} chars - max is 32768)`;
                }
                if (extLength > 30000) {
                    message += ` (Extension config size: ${extLength} chars - max is 32768)`;
                }

                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error saving configuration',
                        message,
                        variant: 'error',
                        mode: 'sticky'
                    })
                );
            });
    }
}