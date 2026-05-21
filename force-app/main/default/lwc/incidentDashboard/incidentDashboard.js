// incidentDashboard.js
import { LightningElement, wire, track } from 'lwc';
import getDashboardSummary from '@salesforce/apex/DashboardController.getDashboardSummary';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

export default class IncidentDashboard extends LightningElement {
    @track summary;
    @track isLoading = false;
    @track error;
    @track showCreateModal = false;

    _summaryResult;

    @wire(getDashboardSummary)
    wiredSummary(result) {
        this._summaryResult = result;
        if (result.data) {
            this.summary  = result.data;
            this.error    = undefined;
        } else if (result.error) {
            this.error   = result.error.body?.message || 'Unknown error';
            this.summary = undefined;
        }
    }

    openCreateModal() {
        this.showCreateModal = true;
    }

    closeCreateModal() {
        this.showCreateModal = false;
    }

    handleIncidentCreated(event) {
        this.showCreateModal = false;
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Incident Created',
                message: 'Incident "' + event.detail.name + '" has been created and AI-scored.',
                variant: 'success'
            })
        );
        // Refresh KPI summary
        refreshApex(this._summaryResult);
        // Refresh child incident list
        const listCmp = this.template.querySelector('c-incident-list');
        if (listCmp) listCmp.refresh();
    }
}
