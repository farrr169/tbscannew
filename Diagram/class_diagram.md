## D.2 — Class Diagram

```mermaid
classDiagram
    class UserModel {
        +String id
        +String name
        +String email
        +String role
        +String? faskes
        +String? photoUrl
        +DateTime createdAt
        +fromMap(map) UserModel$
        +toMap() Map
    }

    class PatientModel {
        +String id
        +String name
        +int age
        +String gender
        +String? address
        +String? phone
        +String createdBy
        +DateTime createdAt
        +fromMap(map) PatientModel$
        +toInsertMap() Map
    }

    class ExaminationModel {
        +String id
        +String patientId
        +String patientName
        +String xrayUrl
        +String? heatmapUrl
        +String label
        +double confidence
        +String recommendation
        +String createdBy
        +DateTime createdAt
        +fromMap(map) ExaminationModel$
        +toInsertMap() Map
        +isTBPositive() bool
    }

    class AuthService {
        -SupabaseClient client
        +getCurrentProfile() UserModel?
        +signIn(email, pass) AuthResponse
        +signUp(email, pass, ...) AuthResponse
        +signOut() void
        +resetPassword(email) void
    }

    class SupabaseService {
        -SupabaseClient client
        +addPatient(p) PatientModel
        +getPatientsStream(uid) Stream
        +getPatient(id) PatientModel?
        +addExamination(e) ExaminationModel
        +getExaminationsStream() Stream
        +getDashboardStats(uid) Map
    }

    class StorageService {
        -SupabaseClient client
        -Uuid uuid
        +uploadXray(file, uid) String
        +uploadHeatmapBytes(bytes, uid) String
        +deleteFile(bucket, path) void
        +getSignedUrl(bucket, path) String
    }

    class ApiService {
        <<static>>
        +checkHealth()$ bool
        +predict(imageFile)$ PredictionResult
    }

    class PdfService {
        <<static>>
        +generateReport(exam, patient, ...)$ Uint8List
    }

    class TBDetector {
        -KerasModel model
        -KerasModel grad_model
        -int IMG_SIZE = 224
        -String GRADCAM_LAYER
        +preprocess(bytes) ndarray
        +predict(tensor) dict
        +generate_gradcam(tensor, bytes) bytes
        +analyze(bytes) dict
    }

    UserModel "1" --> "*" ExaminationModel : creates
    PatientModel "1" --> "*" ExaminationModel : has
    AuthService ..> UserModel : manages
    SupabaseService ..> PatientModel : CRUD
    SupabaseService ..> ExaminationModel : CRUD
    StorageService ..> ExaminationModel : stores URLs
    ApiService ..> TBDetector : calls via HTTP
    PdfService ..> ExaminationModel : uses data
```