import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getLoanMomentumData from '@salesforce/apex/LoanMomentumRuntimeController.getLoanMomentumData';
import getConfig from '@salesforce/apex/LoanMomentumConfigController.getConfig';

// For dev/testing - import mock data (comment out for production)
import MOCK_DATA from './mockData';

export default class LoanMomentumPrint extends LightningElement {
    @api recordId;
    @api devMode = false; // Set to true to use mock data

    @track pairs = [];
    @track productPackage = null;
    @track error;
    @track isLoading = true;

    // Modal state
    @track showModal = false;

    // Section visibility selections (all enabled by default)
    // Dynamic keys are added based on actual section labels in data
    @track sectionSelections = {
        productPackageFields: true,
        loanFields: true
    };

    // Config overrides (same as loanMomentumView)
    overrides = {
        productPackage: {},
        loan: {},
        level1ByLabel: {},
        level2JunctionByLabel: {},
        level2TargetByLabel: {},
        level3ParentByLabel: {},
        level3NestedByLabel: {},
        productPackageSectionsById: {},
        loanSectionsById: {}
    };

    // Get recordId from URL if not passed as property
    @wire(CurrentPageReference)
    getPageReference(pageRef) {
        if (pageRef && pageRef.state && pageRef.state.c__recordId) {
            this.recordId = pageRef.state.c__recordId;
        }
    }

    // Stored wire results for potential refreshApex
    wiredConfigResult;
    wiredDataResult;

    // Fetch config for overrides
    @wire(getConfig)
    wiredConfig(value) {
        this.wiredConfigResult = value;
        const { data, error } = value;
        if (data) {
            this.parseConfig(data);
        } else if (error) {
            this.error = error;
        }
    }

    // Check for dev mode on component init
    connectedCallback() {
        // If devMode is explicitly set or URL contains devMode=true, load mock data
        const urlParams = new URLSearchParams(window.location.search);
        if (this.devMode || urlParams.get('devMode') === 'true') {
            this.loadMockData();
        }
    }

    // Fetch loan data
    @wire(getLoanMomentumData, { productPackageId: '$recordId' })
    wiredData(value) {
        this.wiredDataResult = value;
        const { data, error } = value;
        // Skip if already loaded mock data
        if (this.devMode || new URLSearchParams(window.location.search).get('devMode') === 'true') {
            return;
        }

        if (data) {
            this.error = undefined;
            this.productPackage = this.normalizeProductPackage(data.productPackage);
            this.pairs = this.normalizePairs(data.loanPairs || []);
            this.isLoading = false;
        } else if (error) {
            this.error = error;
            this.isLoading = false;
        }
    }

    // Load mock data for dev/testing
    loadMockData() {
        try {
            this.error = undefined;
            this.productPackage = this.normalizeProductPackage(MOCK_DATA.productPackage);
            this.pairs = this.normalizePairs(MOCK_DATA.loanPairs || []);
            this.isLoading = false;
        } catch (e) {
            this.error = { message: 'Failed to load mock data: ' + e.message };
            this.isLoading = false;
        }
    }

    // --------------------
    // Getters
    // --------------------
    get isReady() {
        return !this.isLoading;
    }

    get hasPairs() {
        return this.pairs && this.pairs.length > 0;
    }

    get hasProductPackage() {
        return this.productPackage && this.productPackage.isVisible !== false;
    }

    get currentDate() {
        return new Date().toLocaleDateString();
    }

    get errorMessage() {
        if (!this.error) return '';
        const msgs = this._reduceErrors(this.error);
        return msgs.join('; ');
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

    // --------------------
    // Loan Summary Table
    // --------------------
    get hasLoanSummary() {
        return this.pairs && this.pairs.length > 0;
    }

    get loanSummaryRows() {
        if (!this.pairs || this.pairs.length === 0) return [];

        return this.pairs.map((pair, index) => {
            // Generate letter: A-Z, then AA, AB, etc.
            const letter = this.indexToLetter(index);

            // Extract GFID from fields
            const gfidField = pair.fields?.find(f =>
                f.apiName?.toLowerCase().includes('gfid') ||
                f.displayLabel?.toLowerCase().includes('gfid')
            );
            const gfid = gfidField?.proposedValue || gfidField?.value || '-';

            // Extract Amount from fields
            const amountField = pair.fields?.find(f =>
                f.apiName?.toLowerCase().includes('amount') ||
                f.displayLabel?.toLowerCase().includes('amount') ||
                f.displayLabel?.toLowerCase().includes('limit')
            );
            const amount = amountField?.proposedValue || amountField?.value || '-';

            // Extract Product/Type from fields
            const productField = pair.fields?.find(f =>
                f.apiName?.toLowerCase().includes('product') ||
                f.apiName?.toLowerCase().includes('facility') ||
                f.displayLabel?.toLowerCase().includes('type of facility') ||
                f.displayLabel?.toLowerCase().includes('product')
            );
            const product = productField?.proposedValue || productField?.value || '-';

            // Page reference (estimated: page 2 + index since PP/summary is on page 1)
            const pageRef = `p. ${index + 2}`;

            return {
                rowKey: `summary-${index}`,
                letter,
                loanName: pair.proposedLoanName || `Loan ${letter}`,
                gfid,
                amount,
                product,
                pageRef
            };
        });
    }

    // Convert index to letter (0=A, 25=Z, 26=AA, 27=AB, etc.)
    indexToLetter(index) {
        let result = '';
        let num = index;

        do {
            result = String.fromCharCode(65 + (num % 26)) + result;
            num = Math.floor(num / 26) - 1;
        } while (num >= 0);

        return result;
    }

    // --------------------
    // Modal Section Options - Shows actual section names from data
    // --------------------
    get sectionOptions() {
        const options = [];

        // Product Package options
        if (this.productPackage && this.productPackage.isVisible !== false) {
            const ppItems = [
                {
                    key: 'productPackageFields',
                    label: 'Product Package Fields',
                    selected: this.sectionSelections.productPackageFields,
                    count: this.productPackage.hasFields ? this.productPackage.fields.length : 0
                }
            ];

            // Add actual PP section names
            if (this.productPackage.hasSections) {
                this.productPackage.sections.forEach((sec) => {
                    const secKey = `ppSec_${sec.id || sec.label}`;
                    ppItems.push({
                        key: secKey,
                        label: sec.label || 'Product Package Section',
                        selected: this.sectionSelections[secKey] !== false,
                        count: sec.isFieldsType ? (sec.fields?.length || 0) : (sec.relatedRecords?.length || 0)
                    });
                });
            }

            options.push({
                category: 'Product Package',
                categoryIconClass: 'category-icon pp',
                categoryKey: 'pp-cat',
                items: ppItems
            });
        }

        // Loan options - show actual section names
        if (this.pairs && this.pairs.length > 0) {
            const loanItems = [
                {
                    key: 'loanFields',
                    label: 'Loan Overview Fields',
                    selected: this.sectionSelections.loanFields,
                    count: this.pairs.reduce((sum, p) => sum + (p.hasFields ? p.fields.length : 0), 0)
                }
            ];

            // Collect unique loan section labels
            const loanSectionLabels = new Set();
            this.pairs.forEach((p) => {
                if (p.hasLoanSections) {
                    p.loanSections.forEach((sec) => loanSectionLabels.add(sec.label));
                }
            });
            loanSectionLabels.forEach((label) => {
                const secKey = `loanSec_${label}`;
                const count = this.pairs.reduce((sum, p) => {
                    const sec = p.loanSections?.find((s) => s.label === label);
                    return sum + (sec?.fields?.length || 0);
                }, 0);
                loanItems.push({
                    key: secKey,
                    label: label,
                    selected: this.sectionSelections[secKey] !== false,
                    count
                });
            });

            options.push({
                category: 'Loan Details',
                categoryIconClass: 'category-icon loan',
                categoryKey: 'loan-cat',
                items: loanItems
            });

            // Related Records - show actual Level 1 & Level 3 section names
            const relatedItems = [];

            // Collect unique Level 1 section labels
            const l1Labels = new Set();
            this.pairs.forEach((p) => {
                if (p.hasLevel1Sections) {
                    p.level1Sections.forEach((sec) => l1Labels.add(sec.label));
                }
            });
            l1Labels.forEach((label) => {
                const secKey = `l1Sec_${label}`;
                const count = this.pairs.reduce((sum, p) => {
                    const sec = p.level1Sections?.find((s) => s.label === label);
                    return sum + (sec?.matchedRecords?.length || 0);
                }, 0);
                relatedItems.push({
                    key: secKey,
                    label: label,
                    selected: this.sectionSelections[secKey] !== false,
                    count
                });
            });

            // Collect unique Level 3 section labels
            const l3Labels = new Set();
            this.pairs.forEach((p) => {
                if (p.hasLevel3Sections) {
                    p.level3Sections.forEach((sec) => l3Labels.add(sec.label));
                }
            });
            l3Labels.forEach((label) => {
                const secKey = `l3Sec_${label}`;
                const count = this.pairs.reduce((sum, p) => {
                    const sec = p.level3Sections?.find((s) => s.label === label);
                    return sum + (sec?.matchedRecords?.length || 0);
                }, 0);
                relatedItems.push({
                    key: secKey,
                    label: label,
                    selected: this.sectionSelections[secKey] !== false,
                    count
                });
            });

            if (relatedItems.length > 0) {
                options.push({
                    category: 'Related Records',
                    categoryIconClass: 'category-icon level',
                    categoryKey: 'level-cat',
                    items: relatedItems
                });
            }

            // Collateral - show actual Level 4 section labels
            const collateralItems = [];
            const l4Labels = new Set();
            this.pairs.forEach((p) => {
                if (p.hasLevel4Sections) {
                    p.level4Sections.forEach((sec) => l4Labels.add(sec.label));
                }
            });
            l4Labels.forEach((label) => {
                const secKey = `l4Sec_${label}`;
                const count = this.pairs.reduce((sum, p) => {
                    const sec = p.level4Sections?.find((s) => s.label === label);
                    return sum + (sec?.matchedRecords?.length || 0);
                }, 0);
                collateralItems.push({
                    key: secKey,
                    label: label,
                    selected: this.sectionSelections[secKey] !== false,
                    count
                });
            });

            if (collateralItems.length > 0) {
                options.push({
                    category: 'Collateral',
                    categoryIconClass: 'category-icon collateral',
                    categoryKey: 'coll-cat',
                    items: collateralItems
                });
            }

            // Child Loans - show actual child loan section types
            const childItems = [];
            const childTypes = new Set();
            this.pairs.forEach((p) => {
                if (p.hasChildLoansSections) {
                    p.childLoansSections.forEach((sec) => childTypes.add(sec.childType));
                }
            });
            childTypes.forEach((childType) => {
                const secKey = `childSec_${childType}`;
                const count = this.pairs.reduce((sum, p) => {
                    const sec = p.childLoansSections?.find((s) => s.childType === childType);
                    return sum + (sec?.childLoanPairs?.length || 0);
                }, 0);
                childItems.push({
                    key: secKey,
                    label: childType || 'Child Loans',
                    selected: this.sectionSelections[secKey] !== false,
                    count
                });
            });

            if (childItems.length > 0) {
                options.push({
                    category: 'Child Loans',
                    categoryIconClass: 'category-icon child',
                    categoryKey: 'child-cat',
                    items: childItems
                });
            }
        }

        return options;
    }

    get totalSectionCount() {
        // Count all available sections from sectionOptions
        return this.sectionOptions.reduce((sum, cat) => sum + cat.items.length, 0);
    }

    get selectedSectionCount() {
        // Count selected sections
        return this.sectionOptions.reduce((sum, cat) => {
            return sum + cat.items.filter((item) => item.selected).length;
        }, 0);
    }

    get allSelected() {
        return this.selectedSectionCount === this.totalSectionCount;
    }

    // Filtered getters based on selections
    get showProductPackage() {
        if (!this.hasProductPackage) return false;
        // Check if any PP section is enabled
        const hasFieldsEnabled = this.sectionSelections.productPackageFields;
        const hasAnySectionEnabled = this.productPackage?.sections?.some(
            (sec) => this.sectionSelections[`ppSec_${sec.id || sec.label}`] !== false
        );
        return hasFieldsEnabled || hasAnySectionEnabled;
    }

    get showProductPackageFields() {
        return this.sectionSelections.productPackageFields;
    }

    get showProductPackageSections() {
        // Show if any PP section is enabled
        return this.productPackage?.sections?.some(
            (sec) => this.sectionSelections[`ppSec_${sec.id || sec.label}`] !== false
        );
    }

    // Get filtered PP sections based on selections
    get filteredProductPackageSections() {
        if (!this.productPackage?.hasSections) return [];
        return this.productPackage.sections.filter(
            (sec) => this.sectionSelections[`ppSec_${sec.id || sec.label}`] !== false
        );
    }

    get showLoanFields() {
        return this.sectionSelections.loanFields;
    }

    get showLoanSections() {
        // Check if any loan section label is enabled
        if (!this.pairs) return false;
        for (const pair of this.pairs) {
            if (pair.hasLoanSections) {
                for (const sec of pair.loanSections) {
                    if (this.sectionSelections[`loanSec_${sec.label}`] !== false) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    get showLevel1Sections() {
        // Check if any L1 section label is enabled
        if (!this.pairs) return false;
        for (const pair of this.pairs) {
            if (pair.hasLevel1Sections) {
                for (const sec of pair.level1Sections) {
                    if (this.sectionSelections[`l1Sec_${sec.label}`] !== false) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    get showLevel3Sections() {
        // Check if any L3 section label is enabled
        if (!this.pairs) return false;
        for (const pair of this.pairs) {
            if (pair.hasLevel3Sections) {
                for (const sec of pair.level3Sections) {
                    if (this.sectionSelections[`l3Sec_${sec.label}`] !== false) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    get showLevel4Sections() {
        // Check if any L4 section label is enabled
        if (!this.pairs) return false;
        for (const pair of this.pairs) {
            if (pair.hasLevel4Sections) {
                for (const sec of pair.level4Sections) {
                    if (this.sectionSelections[`l4Sec_${sec.label}`] !== false) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    get showChildLoansSections() {
        // Check if any child loan section type is enabled
        if (!this.pairs) return false;
        for (const pair of this.pairs) {
            if (pair.hasChildLoansSections) {
                for (const sec of pair.childLoansSections) {
                    if (this.sectionSelections[`childSec_${sec.childType}`] !== false) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    // Get filtered pairs with section visibility applied
    get filteredPairs() {
        if (!this.pairs) return [];

        return this.pairs.map((pair) => {
            // Filter loan sections
            const filteredLoanSections = pair.loanSections?.filter(
                (sec) => this.sectionSelections[`loanSec_${sec.label}`] !== false
            ) || [];

            // Filter level 1 sections
            const filteredLevel1Sections = pair.level1Sections?.filter(
                (sec) => this.sectionSelections[`l1Sec_${sec.label}`] !== false
            ) || [];

            // Filter level 3 sections
            const filteredLevel3Sections = pair.level3Sections?.filter(
                (sec) => this.sectionSelections[`l3Sec_${sec.label}`] !== false
            ) || [];

            // Filter level 4 sections
            const filteredLevel4Sections = pair.level4Sections?.filter(
                (sec) => this.sectionSelections[`l4Sec_${sec.label}`] !== false
            ) || [];

            // Filter child loans sections
            const filteredChildLoansSections = pair.childLoansSections?.filter(
                (sec) => this.sectionSelections[`childSec_${sec.childType}`] !== false
            ) || [];

            return {
                ...pair,
                loanSections: filteredLoanSections,
                hasLoanSections: filteredLoanSections.length > 0,
                level1Sections: filteredLevel1Sections,
                hasLevel1Sections: filteredLevel1Sections.length > 0,
                level3Sections: filteredLevel3Sections,
                hasLevel3Sections: filteredLevel3Sections.length > 0,
                level4Sections: filteredLevel4Sections,
                hasLevel4Sections: filteredLevel4Sections.length > 0,
                childLoansSections: filteredChildLoansSections,
                hasChildLoansSections: filteredChildLoansSections.length > 0
            };
        });
    }

    // --------------------
    // Actions
    // --------------------
    handlePrint() {
        window.print();
    }

    handleClose() {
        window.close();
    }

    handleOpenModal() {
        this.showModal = true;
    }

    handleCloseModal() {
        this.showModal = false;
    }

    handleToggleSection(event) {
        const key = event.target.dataset.key;
        if (key) {
            this.sectionSelections = {
                ...this.sectionSelections,
                [key]: event.target.checked
            };
        }
    }

    // Check if a specific section is visible based on its key
    isSectionVisible(sectionKey) {
        // Default to true if not explicitly set to false
        return this.sectionSelections[sectionKey] !== false;
    }

    handleToggleAll(event) {
        const checked = event.target.checked;
        const newSelections = { ...this.sectionSelections };

        // Toggle all keys from sectionOptions
        this.sectionOptions.forEach((cat) => {
            cat.items.forEach((item) => {
                newSelections[item.key] = checked;
            });
        });

        this.sectionSelections = newSelections;
    }

    handleApplySelections() {
        this.showModal = false;
    }

    // --------------------
    // Config parsing
    // --------------------
    parseConfig(data) {
        try {
            const cfg = JSON.parse(data.configJson || '{}');
            const overrides = {
                productPackage: {},
                loan: {},
                level1ByLabel: {},
                level2JunctionByLabel: {},
                level2TargetByLabel: {},
                level3ParentByLabel: {},
                level3NestedByLabel: {},
                productPackageSectionsById: {},
                loanSectionsById: {}
            };

            if (cfg.productPackage && cfg.productPackage.fieldOverrides) {
                overrides.productPackage = cfg.productPackage.fieldOverrides;
            }
            if (cfg.loan && cfg.loan.fieldOverrides) {
                overrides.loan = cfg.loan.fieldOverrides;
            }
            if (Array.isArray(cfg.level1)) {
                cfg.level1.forEach((row) => {
                    const label = row && row.label ? row.label : '';
                    if (label) overrides.level1ByLabel[label] = row.fieldOverrides || {};
                });
            }
            if (Array.isArray(cfg.level2)) {
                cfg.level2.forEach((row) => {
                    const label = row && row.label ? row.label : '';
                    if (label) {
                        overrides.level2JunctionByLabel[label] = row.junctionFieldOverrides || {};
                        overrides.level2TargetByLabel[label] = row.targetFieldOverrides || {};
                    }
                });
            }
            if (Array.isArray(cfg.level3)) {
                cfg.level3.forEach((row) => {
                    const label = row && row.label ? row.label : '';
                    if (label) {
                        overrides.level3ParentByLabel[label] = row.parentFieldOverrides || {};
                        overrides.level3NestedByLabel[label] = row.nestedChildFieldOverrides || {};
                    }
                });
            }
            if (Array.isArray(cfg.productPackageSections)) {
                cfg.productPackageSections.forEach((sec) => {
                    const secId = sec && sec.id ? sec.id : '';
                    if (secId) overrides.productPackageSectionsById[secId] = sec.fieldOverrides || {};
                });
            }
            if (Array.isArray(cfg.loanSections)) {
                cfg.loanSections.forEach((sec) => {
                    const secId = sec && sec.id ? sec.id : '';
                    if (secId) overrides.loanSectionsById[secId] = sec.fieldOverrides || {};
                });
            }

            this.overrides = overrides;
        } catch (e) {
            // Keep default empty overrides
        }
    }

    // --------------------
    // Field decoration
    // --------------------
    decorateFieldWithOverride(level, sectionLabel, field) {
        if (!field) return field;
        const f = { ...field };

        let map = {};
        switch (level) {
            case 'productPackage':
                map = this.overrides.productPackage || {};
                break;
            case 'loan':
                map = this.overrides.loan || {};
                break;
            case 'level1':
                map = (sectionLabel && this.overrides.level1ByLabel && this.overrides.level1ByLabel[sectionLabel]) || {};
                break;
            case 'level3-parent':
                map = (sectionLabel && this.overrides.level3ParentByLabel && this.overrides.level3ParentByLabel[sectionLabel]) || {};
                break;
            case 'level3-nested':
                map = (sectionLabel && this.overrides.level3NestedByLabel && this.overrides.level3NestedByLabel[sectionLabel]) || {};
                break;
            case 'loanSection':
                map = (sectionLabel && this.overrides.loanSectionsById && this.overrides.loanSectionsById[sectionLabel]) || {};
                break;
            case 'ppSection':
                map = (sectionLabel && this.overrides.productPackageSectionsById && this.overrides.productPackageSectionsById[sectionLabel]) || {};
                break;
            default:
                map = {};
        }

        const apiName = f.apiName;
        const ov = apiName && map ? map[apiName] : null;

        if (ov) {
            if (ov.label) f.displayLabel = ov.label;
            if (ov.helpText) f.helpText = ov.helpText;
        }

        if (!f.displayLabel) f.displayLabel = f.label;
        return f;
    }

    // --------------------
    // Normalize Product Package (with sections)
    // --------------------
    normalizeProductPackage(rawPP) {
        if (!rawPP) return null;

        const fields = (rawPP.fields || [])
            .map((f) => this.decorateFieldWithOverride('productPackage', null, f))
            .filter((f) => (f.value || '').trim() !== '');

        // Process sections
        const rawSections = rawPP.sections || [];
        const sortedSections = [...rawSections]
            .filter((sec) => sec.isVisible !== false)
            .sort((a, b) => {
                const aIdx = a.displayIndex != null ? a.displayIndex : 999;
                const bIdx = b.displayIndex != null ? b.displayIndex : 999;
                return aIdx - bIdx;
            });

        const sections = sortedSections.map((sec) => {
            const sectionId = sec.id || '';

            if (sec.sectionType === 'fields') {
                const secFields = (sec.fields || [])
                    .map((f) => this.decorateFieldWithOverride('ppSection', sectionId, f))
                    .filter((f) => (f.value || '').trim() !== '');

                return {
                    ...sec,
                    fields: secFields,
                    hasFields: secFields.length > 0,
                    isFieldsType: true,
                    isRelatedType: false
                };
            } else if (sec.sectionType === 'related') {
                const relatedRecords = (sec.relatedRecords || []).map((rec, idx) => {
                    const recFields = (rec.fields || [])
                        .map((f) => this.decorateFieldWithOverride('ppSection', sectionId, f))
                        .filter((f) => (f.value || '').trim() !== '');

                    return {
                        ...rec,
                        fields: recFields,
                        hasFields: recFields.length > 0,
                        recordIndex: idx + 1
                    };
                });

                return {
                    ...sec,
                    relatedRecords,
                    hasRecords: relatedRecords.length > 0,
                    isFieldsType: false,
                    isRelatedType: true
                };
            }

            return {
                ...sec,
                isFieldsType: false,
                isRelatedType: false
            };
        });

        const visibleSections = sections.filter((sec) => {
            if (sec.isFieldsType) return sec.hasFields;
            if (sec.isRelatedType) return sec.hasRecords;
            return false;
        });

        return {
            ...rawPP,
            fields,
            hasFields: fields.length > 0,
            sections: visibleSections,
            hasSections: visibleSections.length > 0,
            isVisible: rawPP.isVisible !== false
        };
    }

    // --------------------
    // Normalize Pairs (with full Level 4 support)
    // --------------------
    normalizePairs(sourcePairs) {
        const visiblePairs = (sourcePairs || []).filter((pair) => pair.isVisible !== false);

        return visiblePairs.map((pair, pairIndex) => {
            const hasExistingLoan = !!pair.existingLoanId;
            const loanLetter = this.indexToLetter(pairIndex);

            // Loan fields
            const fields = (pair.fields || [])
                .map((f) => this.decorateFieldWithOverride('loan', null, f))
                .filter((f) => {
                    const ex = (f.existingValue || '').trim();
                    const pr = (f.proposedValue || '').trim();
                    return ex !== '' || pr !== '';
                });

            // Loan sections
            const rawLoanSections = pair.loanSections || [];
            const loanSections = [...rawLoanSections]
                .filter((sec) => sec.isVisible !== false)
                .sort((a, b) => (a.displayIndex || 999) - (b.displayIndex || 999))
                .map((sec) => {
                    const sectionId = sec.id || '';
                    const secFields = (sec.fields || [])
                        .map((f) => this.decorateFieldWithOverride('loanSection', sectionId, f))
                        .filter((f) => {
                            const ex = (f.existingValue || '').trim();
                            const pr = (f.proposedValue || '').trim();
                            return ex !== '' || pr !== '';
                        });

                    return {
                        ...sec,
                        fields: secFields,
                        hasFields: secFields.length > 0,
                        showSection: secFields.length > 0
                    };
                })
                .filter((sec) => sec.showSection);

            // Level 1 sections - matched records for Proposed vs Existing
            const level1Sections = (pair.level1Sections || [])
                .filter((section) => section.isVisible !== false)
                .map((section) => {
                    const sectionLabel = section.label || '';
                    const existingRecords = (section.existingRecords || []).map((rec, idx) => ({
                        ...rec,
                        recordIndex: idx + 1,
                        fields: (rec.fields || [])
                            .map((f) => this.decorateFieldWithOverride('level1', sectionLabel, f))
                            .filter((f) => (f.value || '').trim() !== '')
                    }));
                    const proposedRecords = (section.proposedRecords || []).map((rec, idx) => ({
                        ...rec,
                        recordIndex: idx + 1,
                        fields: (rec.fields || [])
                            .map((f) => this.decorateFieldWithOverride('level1', sectionLabel, f))
                            .filter((f) => (f.value || '').trim() !== '')
                    }));

                    // Create matched records for side-by-side display
                    const matchedRecords = this.matchRecordsByIndex(proposedRecords, existingRecords, sectionLabel);

                    return {
                        ...section,
                        existingRecords,
                        proposedRecords,
                        matchedRecords,
                        hasExisting: existingRecords.length > 0,
                        hasProposed: proposedRecords.length > 0,
                        showSection: existingRecords.length > 0 || proposedRecords.length > 0
                    };
                })
                .filter((sec) => sec.showSection);

            // Level 3 sections - matched records with nested children
            const level3Sections = (pair.level3Sections || [])
                .filter((section) => section.isVisible !== false)
                .map((section) => {
                    const sectionLabel = section.label || '';
                    const existingRecords = (section.existingRecords || []).map((rec, idx) => ({
                        ...rec,
                        recordIndex: idx + 1,
                        fields: (rec.fields || [])
                            .map((f) => this.decorateFieldWithOverride('level3-parent', sectionLabel, f))
                            .filter((f) => (f.value || '').trim() !== ''),
                        nestedChildren: (rec.nestedChildren || []).map((nested, nIdx) => ({
                            ...nested,
                            childIndex: nIdx + 1,
                            fields: (nested.fields || [])
                                .map((nf) => this.decorateFieldWithOverride('level3-nested', sectionLabel, nf))
                                .filter((nf) => (nf.value || '').trim() !== '')
                        })),
                        hasNestedChildren: (rec.nestedChildren || []).length > 0
                    }));
                    const proposedRecords = (section.proposedRecords || []).map((rec, idx) => ({
                        ...rec,
                        recordIndex: idx + 1,
                        fields: (rec.fields || [])
                            .map((f) => this.decorateFieldWithOverride('level3-parent', sectionLabel, f))
                            .filter((f) => (f.value || '').trim() !== ''),
                        nestedChildren: (rec.nestedChildren || []).map((nested, nIdx) => ({
                            ...nested,
                            childIndex: nIdx + 1,
                            fields: (nested.fields || [])
                                .map((nf) => this.decorateFieldWithOverride('level3-nested', sectionLabel, nf))
                                .filter((nf) => (nf.value || '').trim() !== '')
                        })),
                        hasNestedChildren: (rec.nestedChildren || []).length > 0
                    }));

                    // Create matched records for side-by-side display
                    const matchedRecords = this.matchLevel3Records(proposedRecords, existingRecords, sectionLabel);

                    return {
                        ...section,
                        existingRecords,
                        proposedRecords,
                        matchedRecords,
                        hasExisting: existingRecords.length > 0,
                        hasProposed: proposedRecords.length > 0,
                        showSection: existingRecords.length > 0 || proposedRecords.length > 0
                    };
                })
                .filter((sec) => sec.showSection);

            // Level 4 sections (Collateral) - Full nesting
            const level4Sections = (pair.level4Sections || [])
                .filter((section) => section.isVisible !== false)
                .map((section) => {
                    const processRecords = (records) => {
                        return (records || []).map((pledgeRec, pledgeIdx) => {
                            const pledgeFields = (pledgeRec.fields || [])
                                .filter((f) => (f.value || '').toString().trim() !== '')
                                .map((f) => ({ ...f, displayLabel: f.displayLabel || f.label || f.apiName }));

                            let collateral = null;
                            if (pledgeRec.collateral) {
                                const coll = pledgeRec.collateral;
                                const collFields = (coll.fields || [])
                                    .filter((f) => (f.value || '').toString().trim() !== '')
                                    .map((f) => ({ ...f, displayLabel: f.displayLabel || f.label || f.apiName }));

                                // Owners
                                const owners = (coll.owners || []).map((owner, oIdx) => ({
                                    ...owner,
                                    ownerIndex: oIdx + 1,
                                    fields: (owner.fields || [])
                                        .filter((f) => (f.value || '').toString().trim() !== '')
                                        .map((f) => ({ ...f, displayLabel: f.displayLabel || f.label || f.apiName }))
                                }));

                                // Groups/Assets with nested valuations
                                const groups = (coll.groups || []).map((asset, aIdx) => {
                                    const assetFields = (asset.fields || [])
                                        .filter((f) => (f.value || '').toString().trim() !== '')
                                        .map((f) => ({ ...f, displayLabel: f.displayLabel || f.label || f.apiName }));

                                    const children = (asset.children || []).map((val, vIdx) => ({
                                        ...val,
                                        valIndex: vIdx + 1,
                                        fields: (val.fields || [])
                                            .filter((f) => (f.value || '').toString().trim() !== '')
                                            .map((f) => ({ ...f, displayLabel: f.displayLabel || f.label || f.apiName }))
                                    }));

                                    return {
                                        ...asset,
                                        assetIndex: aIdx + 1,
                                        fields: assetFields,
                                        children,
                                        hasChildren: children.length > 0,
                                        childrenLabel: asset.childrenLabel || 'Valuations'
                                    };
                                });

                                // Direct Valuations
                                const valuations = (coll.valuations || []).map((val, vIdx) => ({
                                    ...val,
                                    valIndex: vIdx + 1,
                                    fields: (val.fields || [])
                                        .filter((f) => (f.value || '').toString().trim() !== '')
                                        .map((f) => ({ ...f, displayLabel: f.displayLabel || f.label || f.apiName }))
                                }));

                                collateral = {
                                    ...coll,
                                    fields: collFields,
                                    owners,
                                    groups,
                                    valuations,
                                    hasOwners: owners.length > 0,
                                    hasGroups: groups.length > 0,
                                    hasValuations: valuations.length > 0,
                                    ownersLabel: coll.ownersLabel || 'Owners',
                                    groupsLabel: coll.groupsLabel || 'Assets',
                                    valuationsLabel: coll.valuationsLabel || 'Valuations'
                                };
                            }

                            return {
                                ...pledgeRec,
                                pledgeIndex: pledgeIdx + 1,
                                fields: pledgeFields,
                                collateral
                            };
                        });
                    };

                    const existingRecords = processRecords(section.existingRecords);
                    const proposedRecords = processRecords(section.proposedRecords);

                    // Create matched records for side-by-side display
                    const matchedRecords = this.matchLevel4Records(proposedRecords, existingRecords);

                    return {
                        ...section,
                        existingRecords,
                        proposedRecords,
                        matchedRecords,
                        hasExisting: existingRecords.length > 0,
                        hasProposed: proposedRecords.length > 0,
                        showSection: existingRecords.length > 0 || proposedRecords.length > 0
                    };
                })
                .filter((sec) => sec.showSection);

            // Child Loans Sections (Limits/Sub-Limits)
            const childLoansSections = (pair.childLoansSections || [])
                .filter((clSec) => clSec.isVisible !== false)
                .map((clSection) => {
                    // Process each child loan pair within this section
                    const rawPairs = clSection.childLoanPairs || [];
                    const childLoanPairs = rawPairs.map((childPair, cpIdx) => {
                        const hasExistingChildLoan = !!childPair.existingLoanId;

                        // Process child loan fields (Proposed vs Existing)
                        const rawFields = (childPair.fields || []).filter((f) => {
                            const ex = (f.existingValue || '').trim();
                            const pr = (f.proposedValue || '').trim();
                            return ex !== '' || pr !== '';
                        });

                        // Decorate fields and add isDifferent flag
                        const childFields = rawFields.map((f) => {
                            const pVal = (f.proposedValue || '').trim();
                            const eVal = (f.existingValue || '').trim();
                            const isDifferent = pVal !== '' && eVal !== '' && pVal !== eVal;
                            return {
                                ...f,
                                fieldKey: `childloan-${cpIdx}-${f.apiName}`,
                                displayLabel: f.displayLabel || f.label || f.apiName,
                                proposedValue: pVal || '-',
                                existingValue: eVal || '-',
                                isDifferent
                            };
                        });

                        // Process Level 1 sections for this child loan
                        const childLevel1Sections = (childPair.level1Sections || [])
                            .filter((l1) => l1.isVisible !== false)
                            .map((l1Section) => {
                                const sectionLabel = l1Section.label || '';
                                const existingRecords = (l1Section.existingRecords || []).map((rec, idx) => ({
                                    ...rec,
                                    recordIndex: idx + 1,
                                    fields: (rec.fields || [])
                                        .map((f) => this.decorateFieldWithOverride('level1', sectionLabel, f))
                                        .filter((f) => (f.value || '').trim() !== '')
                                }));
                                const proposedRecords = (l1Section.proposedRecords || []).map((rec, idx) => ({
                                    ...rec,
                                    recordIndex: idx + 1,
                                    fields: (rec.fields || [])
                                        .map((f) => this.decorateFieldWithOverride('level1', sectionLabel, f))
                                        .filter((f) => (f.value || '').trim() !== '')
                                }));

                                // Create matched records for side-by-side display
                                const matchedRecords = this.matchRecordsByIndex(proposedRecords, existingRecords, `cl-${cpIdx}-${sectionLabel}`);

                                return {
                                    ...l1Section,
                                    sectionKey: `cl-${cpIdx}-l1-${l1Section.id || sectionLabel}`,
                                    existingRecords,
                                    proposedRecords,
                                    matchedRecords,
                                    hasExisting: existingRecords.length > 0,
                                    hasProposed: proposedRecords.length > 0,
                                    showSection: existingRecords.length > 0 || proposedRecords.length > 0
                                };
                            })
                            .filter((sec) => sec.showSection);

                        return {
                            ...childPair,
                            pairKey: `childloan-pair-${cpIdx}`,
                            pairIndex: cpIdx + 1,
                            hasExistingChildLoan,
                            fields: childFields,
                            hasFields: childFields.length > 0,
                            level1Sections: childLevel1Sections,
                            hasLevel1Sections: childLevel1Sections.length > 0
                        };
                    });

                    const hasChildPairs = childLoanPairs.length > 0;

                    return {
                        ...clSection,
                        sectionKey: `cl-sec-${clSection.childType || 'child'}`,
                        childLoanPairs,
                        hasChildPairs
                    };
                })
                .filter((sec) => sec.hasChildPairs);

            return {
                ...pair,
                hasExistingLoan,
                loanLetter,
                fields,
                hasFields: fields.length > 0,
                loanSections,
                hasLoanSections: loanSections.length > 0,
                level1Sections,
                hasLevel1Sections: level1Sections.length > 0,
                level3Sections,
                hasLevel3Sections: level3Sections.length > 0,
                level4Sections,
                hasLevel4Sections: level4Sections.length > 0,
                childLoansSections,
                hasChildLoansSections: childLoansSections.length > 0
            };
        });
    }

    // --------------------
    // Match records by index for Proposed vs Existing display
    // --------------------
    matchRecordsByIndex(proposedRecords, existingRecords, sectionLabel) {
        const maxLen = Math.max(proposedRecords.length, existingRecords.length);
        const matched = [];

        for (let i = 0; i < maxLen; i++) {
            const proposed = proposedRecords[i] || null;
            const existing = existingRecords[i] || null;

            // Get all unique field apiNames from both records
            const fieldMap = new Map();
            if (proposed && proposed.fields) {
                proposed.fields.forEach((f) => {
                    fieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: f.value, existingValue: '' });
                });
            }
            if (existing && existing.fields) {
                existing.fields.forEach((f) => {
                    if (fieldMap.has(f.apiName)) {
                        fieldMap.get(f.apiName).existingValue = f.value;
                    } else {
                        fieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: '', existingValue: f.value });
                    }
                });
            }

            const fields = Array.from(fieldMap.entries()).map(([apiName, data]) => {
                const pVal = data.proposedValue || '';
                const eVal = data.existingValue || '';
                // Only mark different if both have values and they differ
                const isDifferent = pVal !== '' && eVal !== '' && pVal !== eVal;
                return {
                    fieldKey: `${sectionLabel}-${i}-${apiName}`,
                    apiName,
                    displayLabel: data.displayLabel,
                    proposedValue: pVal || '-',
                    existingValue: eVal || '-',
                    isDifferent
                };
            });

            matched.push({
                recordKey: `${sectionLabel}-rec-${i}`,
                recordIndex: i + 1,
                fields,
                hasFields: fields.length > 0
            });
        }

        return matched;
    }

    // --------------------
    // Match Level 3 records with nested children
    // --------------------
    matchLevel3Records(proposedRecords, existingRecords, sectionLabel) {
        const maxLen = Math.max(proposedRecords.length, existingRecords.length);
        const matched = [];

        for (let i = 0; i < maxLen; i++) {
            const proposed = proposedRecords[i] || null;
            const existing = existingRecords[i] || null;

            // Match parent fields
            const fieldMap = new Map();
            if (proposed && proposed.fields) {
                proposed.fields.forEach((f) => {
                    fieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: f.value, existingValue: '' });
                });
            }
            if (existing && existing.fields) {
                existing.fields.forEach((f) => {
                    if (fieldMap.has(f.apiName)) {
                        fieldMap.get(f.apiName).existingValue = f.value;
                    } else {
                        fieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: '', existingValue: f.value });
                    }
                });
            }

            const fields = Array.from(fieldMap.entries()).map(([apiName, data]) => {
                const pVal = data.proposedValue || '';
                const eVal = data.existingValue || '';
                const isDifferent = pVal !== '' && eVal !== '' && pVal !== eVal;
                return {
                    fieldKey: `${sectionLabel}-${i}-${apiName}`,
                    apiName,
                    displayLabel: data.displayLabel,
                    proposedValue: pVal || '-',
                    existingValue: eVal || '-',
                    isDifferent
                };
            });

            // Match nested children
            const proposedNested = (proposed && proposed.nestedChildren) || [];
            const existingNested = (existing && existing.nestedChildren) || [];
            const maxNested = Math.max(proposedNested.length, existingNested.length);
            const nestedChildren = [];

            for (let n = 0; n < maxNested; n++) {
                const pNested = proposedNested[n] || null;
                const eNested = existingNested[n] || null;

                const nestedFieldMap = new Map();
                if (pNested && pNested.fields) {
                    pNested.fields.forEach((f) => {
                        nestedFieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: f.value, existingValue: '' });
                    });
                }
                if (eNested && eNested.fields) {
                    eNested.fields.forEach((f) => {
                        if (nestedFieldMap.has(f.apiName)) {
                            nestedFieldMap.get(f.apiName).existingValue = f.value;
                        } else {
                            nestedFieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: '', existingValue: f.value });
                        }
                    });
                }

                const nestedFields = Array.from(nestedFieldMap.entries()).map(([apiName, data]) => {
                    const pVal = data.proposedValue || '';
                    const eVal = data.existingValue || '';
                    const isDifferent = pVal !== '' && eVal !== '' && pVal !== eVal;
                    return {
                        fieldKey: `${sectionLabel}-${i}-child-${n}-${apiName}`,
                        apiName,
                        displayLabel: data.displayLabel,
                        proposedValue: pVal || '-',
                        existingValue: eVal || '-',
                        isDifferent
                    };
                });

                nestedChildren.push({
                    childKey: `${sectionLabel}-${i}-child-${n}`,
                    childIndex: n + 1,
                    fields: nestedFields
                });
            }

            matched.push({
                recordKey: `${sectionLabel}-rec-${i}`,
                recordIndex: i + 1,
                fields,
                hasFields: fields.length > 0,
                nestedChildren,
                hasNestedChildren: nestedChildren.length > 0
            });
        }

        return matched;
    }

    // --------------------
    // Match Level 4 records (Collateral) with full nesting
    // --------------------
    matchLevel4Records(proposedRecords, existingRecords) {
        const maxLen = Math.max(proposedRecords.length, existingRecords.length);
        const matched = [];

        for (let i = 0; i < maxLen; i++) {
            const proposed = proposedRecords[i] || null;
            const existing = existingRecords[i] || null;

            // Match pledge fields
            const fields = this.matchFieldArrays(
                proposed ? proposed.fields : [],
                existing ? existing.fields : [],
                `pledge-${i}`
            );

            // Match collateral
            const pColl = proposed ? proposed.collateral : null;
            const eColl = existing ? existing.collateral : null;
            const hasCollateral = !!(pColl || eColl);

            let collateralFields = [];
            let owners = [];
            let groups = [];
            let directValuations = [];
            let hasOwners = false;
            let hasGroups = false;
            let hasDirectValuations = false;
            let ownersLabel = 'Owners';
            let groupsLabel = 'Assets';
            let directValuationsLabel = 'Valuations';

            if (hasCollateral) {
                collateralFields = this.matchFieldArrays(
                    pColl ? pColl.fields : [],
                    eColl ? eColl.fields : [],
                    `coll-${i}`
                );

                ownersLabel = (pColl && pColl.ownersLabel) || (eColl && eColl.ownersLabel) || 'Owners';
                groupsLabel = (pColl && pColl.groupsLabel) || (eColl && eColl.groupsLabel) || 'Assets';
                directValuationsLabel = (pColl && pColl.valuationsLabel) || (eColl && eColl.valuationsLabel) || 'Valuations';

                // Match owners
                const pOwners = pColl ? pColl.owners || [] : [];
                const eOwners = eColl ? eColl.owners || [] : [];
                owners = this.matchNestedRecords(pOwners, eOwners, `owner-${i}`, 'ownerIndex', 'ownerKey');
                hasOwners = owners.length > 0;

                // Match groups/assets
                const pGroups = pColl ? pColl.groups || [] : [];
                const eGroups = eColl ? eColl.groups || [] : [];
                groups = this.matchAssetRecords(pGroups, eGroups, `asset-${i}`);
                hasGroups = groups.length > 0;

                // Match direct valuations
                const pVals = pColl ? pColl.valuations || [] : [];
                const eVals = eColl ? eColl.valuations || [] : [];
                directValuations = this.matchNestedRecords(pVals, eVals, `dirval-${i}`, 'valIndex', 'valKey');
                hasDirectValuations = directValuations.length > 0;
            }

            matched.push({
                recordKey: `pledge-rec-${i}`,
                recordIndex: i + 1,
                fields,
                hasCollateral,
                collateralKey: `coll-key-${i}`,
                collateralFields,
                hasOwners,
                ownersKey: `owners-key-${i}`,
                ownersLabel,
                owners,
                hasGroups,
                groupsKey: `groups-key-${i}`,
                groupsLabel,
                groups,
                hasDirectValuations,
                directValuationsKey: `dirvals-key-${i}`,
                directValuationsLabel,
                directValuations
            });
        }

        return matched;
    }

    // Helper to match field arrays
    matchFieldArrays(proposedFields, existingFields, prefix) {
        const fieldMap = new Map();
        (proposedFields || []).forEach((f) => {
            fieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: f.value, existingValue: '' });
        });
        (existingFields || []).forEach((f) => {
            if (fieldMap.has(f.apiName)) {
                fieldMap.get(f.apiName).existingValue = f.value;
            } else {
                fieldMap.set(f.apiName, { displayLabel: f.displayLabel, proposedValue: '', existingValue: f.value });
            }
        });

        return Array.from(fieldMap.entries()).map(([apiName, data]) => {
            const pVal = data.proposedValue || '';
            const eVal = data.existingValue || '';
            const isDifferent = pVal !== '' && eVal !== '' && pVal !== eVal;
            return {
                fieldKey: `${prefix}-${apiName}`,
                apiName,
                displayLabel: data.displayLabel,
                proposedValue: pVal || '-',
                existingValue: eVal || '-',
                isDifferent
            };
        });
    }

    // Helper to match nested records (owners, valuations)
    matchNestedRecords(proposedRecs, existingRecs, prefix, indexProp, keyProp) {
        const maxLen = Math.max(proposedRecs.length, existingRecs.length);
        const result = [];

        for (let j = 0; j < maxLen; j++) {
            const pRec = proposedRecs[j] || null;
            const eRec = existingRecs[j] || null;
            const fields = this.matchFieldArrays(
                pRec ? pRec.fields : [],
                eRec ? eRec.fields : [],
                `${prefix}-${j}`
            );

            result.push({
                [keyProp]: `${prefix}-key-${j}`,
                [indexProp]: j + 1,
                fields
            });
        }

        return result;
    }

    // Helper to match asset records with nested valuations
    matchAssetRecords(proposedAssets, existingAssets, prefix) {
        const maxLen = Math.max(proposedAssets.length, existingAssets.length);
        const result = [];

        for (let j = 0; j < maxLen; j++) {
            const pAsset = proposedAssets[j] || null;
            const eAsset = existingAssets[j] || null;

            const fields = this.matchFieldArrays(
                pAsset ? pAsset.fields : [],
                eAsset ? eAsset.fields : [],
                `${prefix}-${j}`
            );

            // Match valuations under asset
            const pVals = pAsset ? pAsset.children || [] : [];
            const eVals = eAsset ? eAsset.children || [] : [];
            const valuations = this.matchNestedRecords(pVals, eVals, `${prefix}-${j}-val`, 'valIndex', 'valKey');
            const hasValuations = valuations.length > 0;
            const valuationsLabel = (pAsset && pAsset.childrenLabel) || (eAsset && eAsset.childrenLabel) || 'Valuations';

            result.push({
                assetKey: `${prefix}-key-${j}`,
                assetIndex: j + 1,
                fields,
                hasValuations,
                valuationsKey: `${prefix}-${j}-vals-key`,
                valuationsLabel,
                valuations
            });
        }

        return result;
    }
}
