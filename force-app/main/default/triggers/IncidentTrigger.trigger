/**
 * IncidentTrigger.trigger
 * Single trigger on Incident__c – all logic delegated to IncidentTriggerHandler.
 */
trigger IncidentTrigger on Incident__c (
    before insert,
    before update,
    after insert,
    after update
) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            IncidentTriggerHandler.beforeInsert(Trigger.new);
        }
        if (Trigger.isUpdate) {
            IncidentTriggerHandler.beforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }
    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            IncidentTriggerHandler.afterInsert(Trigger.new);
        }
        if (Trigger.isUpdate) {
            IncidentTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}
