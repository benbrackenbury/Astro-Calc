//
//  ShutterSpeedViewModel.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 14/04/2023.
//  Copyright © 2023 Ben Brackenbury. All rights reserved.
//

import Foundation

enum ShutterSpeedCalculator {
    static let ruleConstant: Double = 500
    static let defaultFocalLength: Double = 35
    static let defaultCropFactor: Double = 1.1
    static let fullFrameCropFactor: Double = 1
    static let minimumFocalLength: Double = 1
    static let maximumFocalLength: Double = 300
    static let minimumCropFactor: Double = 1.1
    static let maximumCropFactor: Double = 1.9
    static let cropFactorStep: Double = 0.1

    static func clampedFocalLength(_ focalLength: Double) -> Double {
        guard !focalLength.isNaN else { return defaultFocalLength }
        return min(max(focalLength, minimumFocalLength), maximumFocalLength)
    }

    static func clampedCropFactor(_ cropFactor: Double) -> Double {
        guard !cropFactor.isNaN else { return fullFrameCropFactor }
        return min(max(cropFactor, fullFrameCropFactor), maximumCropFactor)
    }

    static func maximumShutterSpeed(focalLength: Double, cropFactor: Double) -> Double {
        let length = clampedFocalLength(focalLength)
        let crop = clampedCropFactor(cropFactor)
        return ruleConstant / (crop * length)
    }
}
