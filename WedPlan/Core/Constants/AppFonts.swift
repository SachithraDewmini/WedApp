//
//  AppFonts.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

struct AppFonts {
    static func heading(_ size: CGFloat) -> Font { 
        .system(size: size, weight: AccessibilityManager.shared.boldTextMode ? .black : .bold, design: .rounded) 
    }
    
    static func subheading(_ size: CGFloat) -> Font { 
        .system(size: size, weight: AccessibilityManager.shared.boldTextMode ? .bold : .semibold) 
    }
    
    static func body(_ size: CGFloat) -> Font { 
        .system(size: size, weight: AccessibilityManager.shared.boldTextMode ? .semibold : .regular) 
    }
    
    static func caption(_ size: CGFloat) -> Font { 
        .system(size: size, weight: AccessibilityManager.shared.boldTextMode ? .bold : .medium) 
    }
}
