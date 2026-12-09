/// Whether the system has granted a permission that the app asks for.
public enum PermissionState: String, CaseIterable, Sendable {
    case authorized
    case denied
    case notDetermined
}
