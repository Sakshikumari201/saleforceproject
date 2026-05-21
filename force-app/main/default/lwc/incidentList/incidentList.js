// incidentList.js
import { LightningElement, track, wire } from 'lwc';
import getIncidents from '@salesforce/apex/IncidentController.getIncidents';
import updateIncidentStatus from '@salesforce/apex/IncidentController.updateIncidentStatus';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';

const PAGE_SIZE = 10;

export default class IncidentList extends NavigationMixin(LightningElement) {
  @track searchTerm = '';
  @track statusFilter = '';
  @track severityFilter = '';
  @track currentPage = 1;
  @track isLoading = false;
  @track error;

  _rawResult;
  _allIncidents = [];

  @wire(getIncidents)
  wiredIncidents(result) {
    this._rawResult = result;
    if (result.data) {
      this._allIncidents = result.data.map(inc => this.formatIncident(inc));
      this.error = undefined;
    } else if (result.error) {
      this.error = result.error.body?.message || 'Error loading incidents';
    }
  }

  formatIncident(inc) {
    const sevMap = { Low: 'sev-low', Medium: 'sev-med', High: 'sev-high', Critical: 'sev-crit' };
    const staMap = { New: 'sta-new', 'In Progress': 'sta-inprog', Escalated: 'sta-esc', Resolved: 'sta-res', Closed: 'sta-closed' };
    const d = inc.Incident_Date__c ? new Date(inc.Incident_Date__c).toLocaleDateString() : '';
    return {
      ...inc,
      analystName: inc.Assigned_Analyst__r?.Name || '—',
      formattedDate: d,
      severityClass: 'badge ' + (sevMap[inc.Severity__c] || ''),
      statusClass: 'badge ' + (staMap[inc.Status__c] || ''),
      rowClass: inc.Severity__c === 'Critical' ? 'critical-row' : ''
    };
  }

  get filteredIncidents() {
    return this._allIncidents.filter(inc => {
      const q = this.searchTerm.toLowerCase();
      const matchSearch = !q || inc.Name?.toLowerCase().includes(q)
        || inc.Incident_Type__c?.toLowerCase().includes(q)
        || inc.analystName?.toLowerCase().includes(q);
      const matchStatus = !this.statusFilter || inc.Status__c === this.statusFilter;
      const matchSeverity = !this.severityFilter || inc.Severity__c === this.severityFilter;
      return matchSearch && matchStatus && matchSeverity;
    });
  }

  get totalRecords() { return this.filteredIncidents.length; }
  get totalPages() { return Math.max(1, Math.ceil(this.totalRecords / PAGE_SIZE)); }
  get hasIncidents() { return this.filteredIncidents.length > 0; }
  get isFirstPage() { return this.currentPage === 1; }
  get isLastPage() { return this.currentPage >= this.totalPages; }

  get paginatedIncidents() {
    const start = (this.currentPage - 1) * PAGE_SIZE;
    return this.filteredIncidents.slice(start, start + PAGE_SIZE);
  }

  get statusOptions() {
    return [
      { label: 'All Statuses', value: '' },
      { label: 'New', value: 'New' },
      { label: 'In Progress', value: 'In Progress' },
      { label: 'Escalated', value: 'Escalated' },
      { label: 'Resolved', value: 'Resolved' },
      { label: 'Closed', value: 'Closed' }
    ];
  }

  get severityOptions() {
    return [
      { label: 'All Severities', value: '' },
      { label: 'Low', value: 'Low' },
      { label: 'Medium', value: 'Medium' },
      { label: 'High', value: 'High' },
      { label: 'Critical', value: 'Critical' }
    ];
  }

  handleSearch(e) { this.searchTerm = e.target.value; this.currentPage = 1; }
  handleStatusFilter(e) { this.statusFilter = e.detail.value; this.currentPage = 1; }
  handleSeverityFilter(e) { this.severityFilter = e.detail.value; this.currentPage = 1; }
  prevPage() { if (!this.isFirstPage) this.currentPage--; }
  nextPage() { if (!this.isLastPage) this.currentPage++; }

  async handleAction(event) {
    const action = event.detail.value;
    const incId = event.target.dataset.id;
    if (action === 'view') {
      this[NavigationMixin.Navigate]({
        type: 'standard__recordPage',
        attributes: { recordId: incId, actionName: 'view' }
      });
      return;
    }
    const statusMap = { inprogress: 'In Progress', escalate: 'Escalated', resolve: 'Resolved' };
    const newStatus = statusMap[action];
    if (!newStatus) return;

    this.isLoading = true;
    try {
      await updateIncidentStatus({ incidentId: incId, newStatus, escalationReason: null });
      await refreshApex(this._rawResult);
      this.dispatchEvent(new ShowToastEvent({
        title: 'Status Updated', message: 'Incident moved to ' + newStatus, variant: 'success'
      }));
    } catch (e) {
      this.error = e.body?.message || 'Update failed';
    } finally {
      this.isLoading = false;
    }
  }

  // Called externally by parent to force refresh
  refresh() {
    refreshApex(this._rawResult);
  }
}
