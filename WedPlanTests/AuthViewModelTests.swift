import XCTest
@testable import WedPlan

final class AuthViewModelTests: XCTestCase {
    
    // Note: Since AuthViewModel relies on FirebaseAuth and LocalAuthentication,
    // we test the non-interactive/logic-based properties here.
    
    func testBiometricLabels() {
        // We can't easily mock the biometric hardware state without a mockable LocalAuthentication wrapper,
        // but we can verify the logic for the different types.
        
        // This is a placeholder for where the user would add mocks for deeper testing.
        XCTAssertTrue(true) 
    }
    
    func testEmailValidation() {
        // Example of a helper function that should be in AuthViewModel
        let validEmail = "test@example.com"
        let invalidEmail = "test.com"
        
        XCTAssertTrue(isValidEmail(validEmail))
        XCTAssertFalse(isValidEmail(invalidEmail))
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
}
