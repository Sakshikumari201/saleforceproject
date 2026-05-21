// createIncident.js
import { LightningElement, track, wire } from 'lwc';
import createIncident from '@salesforce/apex/IncidentController.createIncident';
import analyzeThreat from '@salesforce/apex/ThreatAnalysisService.analyzeThreat';
import getAvailableAnalysts from '@salesforce/apex/IncidentController.getAvailableAnalysts';

export default class CreateIncident extends LightningElement {
  @track incidentName = '';
  @track incidentType = '';
  @track severity = '';
  @track sourceIp = '';
  @track description = '';
  @track assignedAnalystId;
  @track aiResult;
  @track error;
  @track isSaving = false;
  @track isAnalyzing = false;

  // Analyst picklist options
  @track analystOptions = [];

  @wire(getAvailableAnalysts)
  wiredAnalysts({ data, error }) {
    if (data) {
      this.analystOptions = [
        { label: '-- Auto Assign --', value: '' },
        ...data.map(u => ({ label: u.Name, value: u.Id }))
      ];
    }
  }

  get incidentTypeOptions() {
    return [
      { label: 'Malware', value: 'Malware' },
      { label: 'Phishing', value: 'Phishing' },
      { label: 'DDoS', value: 'DDoS' },
      { label: 'Ransomware', value: 'Ransomware' },
      { label: 'Insider Threat', value: 'Insider Threat' },
      { label: 'Data Breach', value: 'Data Breach' },
      { label: 'Zero-Day Exploit', value: 'Zero-Day Exploit' },
      { label: 'Other', value: 'Other' }
    ];
  }

  get severityOptions() {
    return [
      { label: 'Low', value: 'Low' },
      { label: 'Medium', value: 'Medium' },
      { label: 'High', value: 'High' },
      { label: 'Critical', value: 'Critical' }
    ];
  }

  get severityBadgeClass() {
    const s = this.aiResult?.predictedSeverity || '';
    return 'severity-badge severity-' + s.toLowerCase();
  }

  handleInputChange(event) {
    const field = event.target.dataset.field;
    this[field] = event.target.value;
    // Reset AI result if key fields change
    if (['incidentType', 'sourceIp'].includes(field)) {
      this.aiResult = null;
    }
  }

  async handleAiPredict() {
    if (!this.incidentType) {
      this.error = 'Please select an Incident Type before running AI analysis.';
      return;
    }
    this.error = null;
    this.isAnalyzing = true;
    try {
      const result = await analyzeThreat({ incidentType: this.incidentType, sourceIp: this.sourceIp });
      this.aiResult = result;
      // Auto-apply predicted severity
      if (result.predictedSeverity) {
        this.severity = result.predictedSeverity;
      }
    } catch (e) {
      this.error = e.body?.message || 'AI analysis failed.';
    } finally {
      this.isAnalyzing = false;
    }
  }

  async handleCreate() {
    this.error = null;
    if (!this.incidentName || !this.severity || !this.incidentType) {
      this.error = 'Incident Name, Type and Severity are required.';
      return;
    }
    this.isSaving = true;
    try {
      const created = await createIncident({
        incidentName: this.incidentName,
        severity: this.severity,
        incidentType: this.incidentType,
        description: this.description,
        sourceIp: this.sourceIp,
        assignedAnalystId: this.assignedAnalystId || null
      });
      this.dispatchEvent(new CustomEvent('incidentcreated', {
        detail: { id: created.Id, name: this.incidentName }
      }));
    } catch (e) {
      this.error = e.body?.message || 'Failed to create incident.';
    } finally {
      this.isSaving = false;
    }
  }

  handleClose() {
    this.dispatchEvent(new CustomEvent('close'));
  }
}
