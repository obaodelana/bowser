// Flutter's `integration_test` iOS XCUITest bridge exposes an Objective-C macro
// (`INTEGRATION_TEST_IOS_RUNNER`) that uses `class_addMethod` and `NSInvocation`
// to synthesize one XCTestCase method per Dart test. Swift cannot invoke that
// macro or `NSInvocation`, so this thin Objective-C shim lives alongside the
// Swift `RunnerTests.swift` target.
@import UIKit;
@import XCTest;
#import "FLTIntegrationTestRunner.h"
#import "IntegrationTestIosTest.h"

INTEGRATION_TEST_IOS_RUNNER(IntegrationTests)
