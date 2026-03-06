import { LightningElement, api, track, wire } from 'lwc';
import getConfig from '@salesforce/apex/LoanMomentumConfigController.getConfig';
import getLoansForProductPackage from '@salesforce/apex/LoanMomentumRuntimeController.getLoansForProductPackage';

export default class LoanMomentumUI extends LightningElement {
    @api recordId; // Product Package Id

    @track config;
    @track rawJson;
    @track loadError;
    @track isLoading = true;

    @track loans = [];
    @track loansError;
    @track loansErrorMessage;

    // -----------------------------
    // CONFIG
    // -----------------------------
    wiredConfigResult;
    wiredLoansResult;

    @wire(getConfig)
    wiredConfig(value) {
        this.wiredConfigResult = value;
        const { error, data } = value;
        if (data) {
            try {
                this.config = JSON.parse(data.configJson || '{}');
            } catch (e) {
                this.config = null;
                this.loadError = e;
            }
        } else if (error) {
            this.loadError = error;
            this.config = null;
        }
        this.isLoading = false;
        this.refreshRawJson();
    }

    refreshRawJson() {
        try {
            this.rawJson = this.config ? JSON.stringify(this.config, null, 2) : '{}';
        } catch (e) {
            this.rawJson = '{}';
        }
    }

    // -----------------------------
    // LOANS FOR PRODUCT PACKAGE
    // -----------------------------
    @wire(getLoansForProductPackage, { productPackageId: '$recordId' })
    wiredLoans(value) {
        this.wiredLoansResult = value;
        const { error, data } = value;
        if (data) {
            this.loansError = null;
            this.loans = (data || []).map((loan) => ({
                id: loan.Id,
                name: loan.Name,
                gfid: loan.cm_GFID__c,
                currency: loan.LLC_BI__Currency__c,
                amount: loan.LLC_BI__Amount__c,
                maturityDate: loan.LLC_BI__Maturity_Date__c
            }));
        } else if (error) {
            this.loans = [];
            this.loansError = error;
            const msgs = this._reduceErrors(error);
            this.loansErrorMessage = msgs.length > 0
                ? msgs.join('; ')
                : 'Unknown error loading loans.';
        }
    }

    get hasLoans() {
        return this.loans && this.loans.length > 0;
    }

    get loadErrorMessage() {
        if (!this.loadError) return '';
        const msgs = this._reduceErrors(this.loadError);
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

    // -----------------------------
    // DERIVED CONFIG GETTERS
    // -----------------------------
    get productPackageObject() {
        return this.config?.productPackage?.objectApiName || '';
    }

    get productPackageFields() {
        return this.config?.productPackage?.fields || '';
    }

    get productPackageInstruction() {
        return this.config?.productPackage?.instructionalText || '';
    }

    get loanObject() {
        return this.config?.loan?.objectApiName || '';
    }

    get loanLookupToPP() {
        return this.config?.loan?.lookupToProductPackage || '';
    }

    get loanFields() {
        return this.config?.loan?.fields || '';
    }

    get loanInstruction() {
        return this.config?.loan?.instructionalText || '';
    }

    get hasLevel1() {
        return this.config &&
            Array.isArray(this.config.level1) &&
            this.config.level1.length > 0;
    }

    get level1Objects() {
        if (!this.hasLevel1) {
            return [];
        }
        return this.config.level1.map((row, index) => ({
            id: row.id || `lvl1-${index + 1}`,
            label: row.label,
            objectApiName: row.objectApiName,
            lookupToLoan: row.lookupToLoan,
            fields: row.fields,
            instructionalText: row.instructionalText
        }));
    }

    get hasLevel2() {
        return this.config &&
            Array.isArray(this.config.level2) &&
            this.config.level2.length > 0;
    }

    get level2Objects() {
        if (!this.hasLevel2) {
            return [];
        }
        return this.config.level2.map((row, index) => ({
            id: row.id || `lvl2-${index + 1}`,
            label: row.label,
            junctionObjectApiName: row.junctionObjectApiName,
            junctionLookupToLoan: row.junctionLookupToLoan,
            junctionLookupToTarget: row.junctionLookupToTarget,
            junctionFields: row.junctionFields,
            targetObjectApiName: row.targetObjectApiName,
            targetFields: row.targetFields,
            instructionalText: row.instructionalText
        }));
    }

    get hasLevel3() {
        return this.config &&
            Array.isArray(this.config.level3) &&
            this.config.level3.length > 0;
    }

    get level3Objects() {
        if (!this.hasLevel3) {
            return [];
        }
        return this.config.level3.map((row, index) => ({
            id: row.id || `lvl3-${index + 1}`,
            label: row.label,
            parentObjectApiName: row.parentObjectApiName,
            parentLookupToLoan: row.parentLookupToLoan,
            parentFields: row.parentFields,
            nestedChildObjectApiName: row.nestedChildObjectApiName,
            nestedChildLookupToParent: row.nestedChildLookupToParent,
            nestedChildFields: row.nestedChildFields,
            nestedChildrenLabel: row.nestedChildrenLabel,
            instructionalText: row.instructionalText
        }));
    }
}