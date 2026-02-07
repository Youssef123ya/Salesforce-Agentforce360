/**
 * PortfolioValueCalculator
 * Calculates the total portfolio value of financial accounts
 * Used by the Portfolio Insights Agent
 */
public with sharing class PortfolioValueCalculator {
    
    /**
     * Invocable method to calculate total portfolio value
     * @param requests List of PortfolioRequest containing filter criteria
     * @return List of PortfolioResponse containing the total value
     */
    @InvocableMethod(label='Calculate Total Value' description='Calculates the total portfolio value of financial accounts')
    public static List<PortfolioResponse> calculateTotalValue(List<PortfolioRequest> requests) {
        List<PortfolioResponse> responses = new List<PortfolioResponse>();
        
        for (PortfolioRequest request : requests) {
            PortfolioResponse response = new PortfolioResponse();
            
            String status = String.isNotBlank(request.status) ? request.status : 'Active';
            String accountType = request.accountType;
            
            // Build dynamic query using Financial Services Cloud fields
            String query = 'SELECT SUM(FinServ__Balance__c) totalValue FROM FinServ__FinancialAccount__c WHERE FinServ__Status__c = :status';
            
            // Add account type filter if provided
            if (String.isNotBlank(accountType)) {
                query += ' AND FinServ__FinancialAccountType__c = :accountType';
            }
            
            // Execute query
            List<AggregateResult> results = Database.query(query);
            
            if (!results.isEmpty() && results[0].get('totalValue') != null) {
                response.totalValue = (Decimal) results[0].get('totalValue');
            } else {
                response.totalValue = 0;
            }
            
            responses.add(response);
        }
        
        return responses;
    }
    
    /**
     * Request wrapper class for invocable inputs
     */
    public class PortfolioRequest {
        @InvocableVariable(label='Status' description='Filter by status (e.g., Active, Closed). Defaults to Active if not provided.')
        public String status;
        
        @InvocableVariable(label='Account Type' description='Filter by account type (e.g., Mortgage, Loan). Leave empty for all types.')
        public String accountType;
    }
    
    /**
     * Response wrapper class for invocable outputs
     */
    public class PortfolioResponse {
        @InvocableVariable(label='Total Value' description='Total value of all financial accounts matching the criteria')
        public Decimal totalValue;
    }
}
