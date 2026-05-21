// notificationPanel.js
import { LightningElement, track, wire } from 'lwc';
import getCriticalIncidents from '@salesforce/apex/DashboardController.getCriticalIncidents';
import { refreshApex } from '@salesforce/apex';

const REFRESH_INTERVAL = 30000; // 30 seconds

export default class NotificationPanel extends LightningElement {
  @track isLoading = true;
  @track error;
  _rawResult;
  _intervalId;
  _allAlerts = [];

  @wire(getCriticalIncidents)
  wiredAlerts(result) {
    this._rawResult = result;
    if (result.data) {
      this._allAlerts = result.data.map(inc => ({
        ...inc,
        analystName: inc.Assigned_Analyst__r?.Name || 'Unassigned',
        formattedDate: inc.Incident_Date__c
          ? new Date(inc.Incident_Date__c).toLocaleString()
          : ''
      }));
      this.isLoading = false;
      this.error = undefined;
    } else if (result.error) {
      this.error = result.error.body?.message || 'Error loading alerts';
      this.isLoading = false;
    }
  }

  connectedCallback() {
    this._intervalId = setInterval(() => {
      refreshApex(this._rawResult);
    }, REFRESH_INTERVAL);
  }

  disconnectedCallback() {
    if (this._intervalId) clearInterval(this._intervalId);
  }

  get criticalAlerts() { return this._allAlerts; }
  get alertCount() { return this._allAlerts.length; }
  get hasAlerts() { return this._allAlerts.length > 0; }
  get badgeClass() { return this._allAlerts.length > 0 ? 'alert-badge alert-badge-active' : 'alert-badge'; }

  manualRefresh() {
    this.isLoading = true;
    refreshApex(this._rawResult).finally(() => { this.isLoading = false; });
  }
}
