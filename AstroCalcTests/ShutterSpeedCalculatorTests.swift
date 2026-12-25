import Foundation
import Testing
@testable import AstroCalc

struct ShutterSpeedCalculatorTests {
    @Test func fullFrame35mmMatches500Rule() {
        let speed = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 35, cropFactor: 1)
        #expect(abs(speed - 500.0 / 35.0) < 0.0001)
    }

    @Test func croppedSensorShortensExposure() {
        let fullFrame = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: 1)
        let cropped = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: 1.5)
        #expect(cropped < fullFrame)
        #expect(abs(cropped - 500.0 / (1.5 * 50.0)) < 0.0001)
    }

    @Test func clampsInvalidFocalLength() {
        let tooLow = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 0, cropFactor: 1)
        let negative = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: -50, cropFactor: 1)
        let negativeInfinity = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: -.infinity, cropFactor: 1)
        let minimum = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: ShutterSpeedCalculator.minimumFocalLength, cropFactor: 1)
        #expect(tooLow == minimum)
        #expect(negative == minimum)
        #expect(negativeInfinity == minimum)

        let tooHigh = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 1000, cropFactor: 1)
        let positiveInfinity = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: .infinity, cropFactor: 1)
        let maximum = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: ShutterSpeedCalculator.maximumFocalLength, cropFactor: 1)
        #expect(tooHigh == maximum)
        #expect(positiveInfinity == maximum)
    }

    @Test func clampsInvalidCropFactor() {
        let zero = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: 0)
        let negative = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: -1.5)
        let negativeInfinity = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: -.infinity)
        let fullFrame = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: ShutterSpeedCalculator.fullFrameCropFactor)
        #expect(zero == fullFrame)
        #expect(negative == fullFrame)
        #expect(negativeInfinity == fullFrame)

        let tooHigh = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: 3.0)
        let positiveInfinity = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: .infinity)
        let maximum = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: ShutterSpeedCalculator.maximumCropFactor)
        #expect(tooHigh == maximum)
        #expect(positiveInfinity == maximum)
    }

    @Test func nanInputsFallBackToSafeDefaults() {
        let nanFocal = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: .nan, cropFactor: 1.5)
        let defaultFocal = ShutterSpeedCalculator.maximumShutterSpeed(
            focalLength: ShutterSpeedCalculator.defaultFocalLength,
            cropFactor: 1.5
        )
        #expect(nanFocal.isFinite)
        #expect(nanFocal == defaultFocal)

        let nanCrop = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: 50, cropFactor: .nan)
        let fullFrame = ShutterSpeedCalculator.maximumShutterSpeed(
            focalLength: 50,
            cropFactor: ShutterSpeedCalculator.fullFrameCropFactor
        )
        #expect(nanCrop.isFinite)
        #expect(nanCrop == fullFrame)

        let bothNaN = ShutterSpeedCalculator.maximumShutterSpeed(focalLength: .nan, cropFactor: .signalingNaN)
        let defaults = ShutterSpeedCalculator.maximumShutterSpeed(
            focalLength: ShutterSpeedCalculator.defaultFocalLength,
            cropFactor: ShutterSpeedCalculator.fullFrameCropFactor
        )
        #expect(bothNaN.isFinite)
        #expect(bothNaN == defaults)
    }

    @Test func resultStaysPositiveAndFiniteAtExtremes() {
        let longest = ShutterSpeedCalculator.maximumShutterSpeed(
            focalLength: ShutterSpeedCalculator.minimumFocalLength,
            cropFactor: ShutterSpeedCalculator.fullFrameCropFactor
        )
        let shortest = ShutterSpeedCalculator.maximumShutterSpeed(
            focalLength: ShutterSpeedCalculator.maximumFocalLength,
            cropFactor: ShutterSpeedCalculator.maximumCropFactor
        )
        #expect(longest == 500)
        #expect(shortest > 0 && shortest.isFinite)
        #expect(shortest < longest)
    }
}
