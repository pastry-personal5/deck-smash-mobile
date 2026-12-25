import Infrastructure
import Testing

@Test func infrastructureReachesBothInnerLayers() {
    #expect(InfrastructureLayer.reach == ["Domain", "Application", "Infrastructure"])
}
