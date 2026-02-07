Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
for(String objName : globalDescribe.keySet()) {
    if(objName.containsIgnoreCase('financial') || objName.containsIgnoreCase('mortgage') || objName.containsIgnoreCase('loan')) {
        System.debug('Found object: ' + objName);
    }
}
