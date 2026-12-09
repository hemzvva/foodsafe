import SwiftData

/// The migration plan of the store (DATA-MODEL §9): one schema, no stages yet.
public enum FoodSafeMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [FoodSafeSchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}
