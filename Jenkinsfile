// Pipeline CI/CD cho ung dung Cua hang Hang Tran (Streamlit + SQLite), chay tren Jenkins cai truc tiep tren Windows.
// Moi stage goi mot script trong thu muc scripts/ de de doc, de test tay.
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()                         // khong cho 2 lan build chay chong len nhau (cung 1 cong, cung 1 thu muc staging)
        buildDiscarder(logRotator(numToKeepStr: '30'))    // giu 30 lan build gan nhat
    }

    triggers {
        pollSCM('H/2 * * * *')                            // moi ~2 phut hoi GitHub: co commit moi khong?
    }

    environment {
        PYTHON       = 'C:\\Program Files\\Python313\\python.exe' // neu Jenkins khong tim thay python: ghi duong dan day du, vi du C:\\Program Files\\Python313\\python.exe
        STAGING_ROOT = 'C:\\staging'                      // thu muc staging (releases, current, logs)
        SERVICE_NAME = 'HangTranStaging'                  // ten Windows Service cua ung dung
        APP_PORT     = '8501'                             // cong ung dung (khac cong 8080 cua Jenkins)
        LINT_MIN_SCORE = '8.8'                            // nguong diem pylint (0-10): diem hien tai 9.32, tru ~0.5 de khoa chuan
    }

    stages {
        stage('Checkout') {
            steps { checkout scm }
        }
        stage('Build') {
            steps { powershell '& .\\scripts\\build.ps1' }
        }
        stage('Quality') {
            steps { powershell '& .\\scripts\\lint.ps1' }
            post { always { archiveArtifacts artifacts: 'lint-report.txt', allowEmptyArchive: true } }
        }
        stage('Test') {
            steps { powershell '& .\\scripts\\test.ps1' }
        }
        stage('Package') {
            steps {
                powershell '& .\\scripts\\package.ps1 -BuildNumber $env:BUILD_NUMBER'
                archiveArtifacts artifacts: 'app-*.zip', fingerprint: true
            }
        }
        stage('Deploy') {
            steps { powershell '& .\\scripts\\deploy.ps1 -BuildNumber $env:BUILD_NUMBER' }
        }
        stage('Smoke test') {
            steps { powershell '& .\\scripts\\smoke.ps1' }
        }
    }

    post {
        always  { junit allowEmptyResults: true, testResults: 'test-results/*.xml' }
        success { echo "Pipeline OK - build ${env.BUILD_NUMBER} dang chay o staging" }
        failure { echo 'Pipeline FAILED - xem stage do de biet loi o dau' }
    }
}
