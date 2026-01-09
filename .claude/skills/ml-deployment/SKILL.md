---
name: ml-deployment
description: "ML 모델 배포 및 서빙. MLflow, BentoML, TensorFlow Serving, 모델 버저닝, A/B 테스트. Use for ML deployment. Keywords: ml, mlops, mlflow, bentoml, model-serving, inference, deployment."
---

# ML Model Deployment & Serving

ML 모델을 프로덕션 환경에 배포하고 서빙합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: model-packager
    trigger: 모델 패키징 시
    role: 모델 직렬화 및 의존성 관리

  - name: serving-architect
    trigger: 서빙 설계 시
    role: 인퍼런스 파이프라인 구축

  - name: mlops-engineer
    trigger: MLOps 구성 시
    role: CI/CD 및 모니터링 설정
```

## MLflow 모델 관리

```python
# src/ml/tracking.py
import mlflow
from mlflow.tracking import MlflowClient
import pandas as pd
import numpy as np
from typing import Any, Dict, Optional

# MLflow 설정
mlflow.set_tracking_uri(os.environ.get("MLFLOW_TRACKING_URI", "http://localhost:5000"))
mlflow.set_experiment("production-models")

class ModelTracker:
    def __init__(self, experiment_name: str):
        self.client = MlflowClient()
        mlflow.set_experiment(experiment_name)

    def log_training_run(
        self,
        model: Any,
        params: Dict[str, Any],
        metrics: Dict[str, float],
        artifacts: Optional[Dict[str, str]] = None,
        tags: Optional[Dict[str, str]] = None,
    ) -> str:
        """학습 실행 로깅"""
        with mlflow.start_run() as run:
            # 파라미터 로깅
            mlflow.log_params(params)

            # 메트릭 로깅
            mlflow.log_metrics(metrics)

            # 태그 설정
            if tags:
                mlflow.set_tags(tags)

            # 모델 로깅 (프레임워크별)
            if hasattr(model, 'save_pretrained'):  # Hugging Face
                mlflow.transformers.log_model(model, "model")
            elif hasattr(model, 'save'):  # Keras/TF
                mlflow.tensorflow.log_model(model, "model")
            elif hasattr(model, 'booster_'):  # XGBoost
                mlflow.xgboost.log_model(model, "model")
            else:  # Sklearn 등
                mlflow.sklearn.log_model(model, "model")

            # 추가 아티팩트
            if artifacts:
                for name, path in artifacts.items():
                    mlflow.log_artifact(path, name)

            return run.info.run_id

    def register_model(
        self,
        run_id: str,
        model_name: str,
        stage: str = "Staging"
    ) -> str:
        """모델 레지스트리 등록"""
        model_uri = f"runs:/{run_id}/model"

        # 모델 등록
        mv = mlflow.register_model(model_uri, model_name)

        # 스테이지 전환
        self.client.transition_model_version_stage(
            name=model_name,
            version=mv.version,
            stage=stage
        )

        return mv.version

    def promote_model(
        self,
        model_name: str,
        version: str,
        to_stage: str = "Production"
    ):
        """모델 프로모션"""
        # 기존 Production 모델 아카이브
        if to_stage == "Production":
            for mv in self.client.search_model_versions(f"name='{model_name}'"):
                if mv.current_stage == "Production":
                    self.client.transition_model_version_stage(
                        name=model_name,
                        version=mv.version,
                        stage="Archived"
                    )

        # 새 버전 프로모션
        self.client.transition_model_version_stage(
            name=model_name,
            version=version,
            stage=to_stage
        )

    def load_model(self, model_name: str, stage: str = "Production"):
        """모델 로드"""
        model_uri = f"models:/{model_name}/{stage}"
        return mlflow.pyfunc.load_model(model_uri)


# 모델 비교
def compare_models(
    current_model_uri: str,
    candidate_model_uri: str,
    test_data: pd.DataFrame,
    target_col: str,
    metrics: list = ["accuracy", "f1", "precision", "recall"]
) -> Dict[str, Dict[str, float]]:
    """두 모델 성능 비교"""
    from sklearn.metrics import accuracy_score, f1_score, precision_score, recall_score

    current_model = mlflow.pyfunc.load_model(current_model_uri)
    candidate_model = mlflow.pyfunc.load_model(candidate_model_uri)

    X_test = test_data.drop(columns=[target_col])
    y_test = test_data[target_col]

    results = {}

    for name, model in [("current", current_model), ("candidate", candidate_model)]:
        predictions = model.predict(X_test)
        results[name] = {
            "accuracy": accuracy_score(y_test, predictions),
            "f1": f1_score(y_test, predictions, average="weighted"),
            "precision": precision_score(y_test, predictions, average="weighted"),
            "recall": recall_score(y_test, predictions, average="weighted"),
        }

    return results
```

## BentoML 서빙

```python
# src/ml/service.py
import bentoml
from bentoml.io import JSON, NumpyNdarray
import numpy as np
from pydantic import BaseModel
from typing import List, Optional

# 입력/출력 스키마
class PredictionInput(BaseModel):
    features: List[float]
    model_version: Optional[str] = None

class PredictionOutput(BaseModel):
    prediction: float
    probabilities: Optional[List[float]] = None
    model_version: str
    latency_ms: float

# 모델 로드
model_ref = bentoml.sklearn.get("classifier_model:latest")
runner = model_ref.to_runner()

# 서비스 정의
svc = bentoml.Service("ml-prediction-service", runners=[runner])

@svc.api(input=JSON(pydantic_model=PredictionInput), output=JSON(pydantic_model=PredictionOutput))
async def predict(input_data: PredictionInput) -> PredictionOutput:
    """예측 API"""
    import time
    start_time = time.time()

    features = np.array(input_data.features).reshape(1, -1)

    # 예측 실행
    prediction = await runner.predict.async_run(features)

    # 확률 계산 (가능한 경우)
    probabilities = None
    if hasattr(runner, 'predict_proba'):
        probabilities = (await runner.predict_proba.async_run(features))[0].tolist()

    latency = (time.time() - start_time) * 1000

    return PredictionOutput(
        prediction=float(prediction[0]),
        probabilities=probabilities,
        model_version=model_ref.tag.version,
        latency_ms=round(latency, 2)
    )

@svc.api(input=NumpyNdarray(), output=NumpyNdarray())
async def batch_predict(input_array: np.ndarray) -> np.ndarray:
    """배치 예측 API"""
    return await runner.predict.async_run(input_array)

# 헬스체크
@svc.api(input=JSON(), output=JSON())
async def health():
    return {"status": "healthy", "model": model_ref.tag.name}
```

## FastAPI 인퍼런스 서버

```python
# src/ml/server.py
from fastapi import FastAPI, HTTPException, BackgroundTasks
from pydantic import BaseModel
from typing import List, Dict, Any, Optional
import numpy as np
import asyncio
from contextlib import asynccontextmanager
import mlflow

class InferenceRequest(BaseModel):
    instances: List[Dict[str, Any]]
    parameters: Optional[Dict[str, Any]] = None

class InferenceResponse(BaseModel):
    predictions: List[Any]
    model_name: str
    model_version: str

class ModelServer:
    def __init__(self):
        self.models: Dict[str, Any] = {}
        self.model_info: Dict[str, Dict] = {}

    async def load_model(self, name: str, uri: str):
        """모델 비동기 로드"""
        loop = asyncio.get_event_loop()
        model = await loop.run_in_executor(
            None, mlflow.pyfunc.load_model, uri
        )
        self.models[name] = model
        self.model_info[name] = {
            "uri": uri,
            "loaded_at": datetime.now().isoformat()
        }

    async def predict(
        self,
        model_name: str,
        instances: List[Dict]
    ) -> List[Any]:
        """예측 실행"""
        if model_name not in self.models:
            raise ValueError(f"Model {model_name} not loaded")

        model = self.models[model_name]
        df = pd.DataFrame(instances)

        loop = asyncio.get_event_loop()
        predictions = await loop.run_in_executor(
            None, model.predict, df
        )

        return predictions.tolist()

model_server = ModelServer()

@asynccontextmanager
async def lifespan(app: FastAPI):
    # 시작 시 모델 로드
    await model_server.load_model(
        "classifier",
        "models:/classifier_model/Production"
    )
    yield
    # 종료 시 정리
    model_server.models.clear()

app = FastAPI(lifespan=lifespan)

@app.post("/v1/models/{model_name}/predict", response_model=InferenceResponse)
async def predict(model_name: str, request: InferenceRequest):
    try:
        predictions = await model_server.predict(
            model_name,
            request.instances
        )

        return InferenceResponse(
            predictions=predictions,
            model_name=model_name,
            model_version=model_server.model_info[model_name].get("uri", "unknown")
        )
    except ValueError as e:
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/v1/models/{model_name}/reload")
async def reload_model(
    model_name: str,
    background_tasks: BackgroundTasks,
    uri: Optional[str] = None
):
    """모델 핫 리로드"""
    model_uri = uri or f"models:/{model_name}/Production"
    background_tasks.add_task(model_server.load_model, model_name, model_uri)
    return {"status": "reloading", "model": model_name}

@app.get("/health")
async def health():
    return {
        "status": "healthy",
        "models": list(model_server.models.keys())
    }
```

## Kubernetes 배포

```yaml
# k8s/model-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ml-model-server
  labels:
    app: ml-model-server
spec:
  replicas: 3
  selector:
    matchLabels:
      app: ml-model-server
  template:
    metadata:
      labels:
        app: ml-model-server
    spec:
      containers:
      - name: model-server
        image: ml-model-server:latest
        ports:
        - containerPort: 8080
        resources:
          requests:
            memory: "2Gi"
            cpu: "1000m"
            nvidia.com/gpu: "1"  # GPU 사용 시
          limits:
            memory: "4Gi"
            cpu: "2000m"
            nvidia.com/gpu: "1"
        env:
        - name: MLFLOW_TRACKING_URI
          valueFrom:
            secretKeyRef:
              name: ml-secrets
              key: mlflow-uri
        - name: MODEL_NAME
          value: "classifier_model"
        livenessProbe:
          httpGet:
            path: /health
            port: 8080
          initialDelaySeconds: 60
          periodSeconds: 30
        readinessProbe:
          httpGet:
            path: /health
            port: 8080
          initialDelaySeconds: 30
          periodSeconds: 10
        volumeMounts:
        - name: model-cache
          mountPath: /models
      volumes:
      - name: model-cache
        emptyDir:
          sizeLimit: 10Gi
---
apiVersion: v1
kind: Service
metadata:
  name: ml-model-server
spec:
  selector:
    app: ml-model-server
  ports:
  - port: 80
    targetPort: 8080
  type: ClusterIP
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: ml-model-server-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: ml-model-server
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Pods
    pods:
      metric:
        name: inference_requests_per_second
      target:
        type: AverageValue
        averageValue: "100"
```

## A/B 테스트 설정

```yaml
# k8s/ab-test.yaml (Istio)
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: ml-model-ab-test
spec:
  hosts:
  - ml-model-server
  http:
  - match:
    - headers:
        x-model-version:
          exact: "v2"
    route:
    - destination:
        host: ml-model-server
        subset: v2
  - route:
    - destination:
        host: ml-model-server
        subset: v1
      weight: 90
    - destination:
        host: ml-model-server
        subset: v2
      weight: 10
---
apiVersion: networking.istio.io/v1beta1
kind: DestinationRule
metadata:
  name: ml-model-server
spec:
  host: ml-model-server
  subsets:
  - name: v1
    labels:
      version: v1
  - name: v2
    labels:
      version: v2
```

## 모니터링

```python
# src/ml/monitoring.py
from prometheus_client import Counter, Histogram, Gauge
import time

# 메트릭 정의
PREDICTION_COUNTER = Counter(
    'ml_predictions_total',
    'Total number of predictions',
    ['model_name', 'model_version']
)

PREDICTION_LATENCY = Histogram(
    'ml_prediction_latency_seconds',
    'Prediction latency in seconds',
    ['model_name'],
    buckets=[.01, .025, .05, .1, .25, .5, 1.0, 2.5]
)

MODEL_DRIFT_SCORE = Gauge(
    'ml_model_drift_score',
    'Model drift detection score',
    ['model_name']
)

FEATURE_DISTRIBUTION = Histogram(
    'ml_feature_distribution',
    'Feature value distribution',
    ['model_name', 'feature_name']
)

def track_prediction(model_name: str, model_version: str, latency: float):
    """예측 추적"""
    PREDICTION_COUNTER.labels(
        model_name=model_name,
        model_version=model_version
    ).inc()

    PREDICTION_LATENCY.labels(model_name=model_name).observe(latency)

def track_feature_distribution(model_name: str, features: dict):
    """피처 분포 추적"""
    for name, value in features.items():
        if isinstance(value, (int, float)):
            FEATURE_DISTRIBUTION.labels(
                model_name=model_name,
                feature_name=name
            ).observe(value)
```

## 출력 형식

```
🤖 ML 모델 배포 완료

모델:
├── 이름: classifier_model
├── 버전: v2.3.1
├── 프레임워크: scikit-learn
└── 크기: 125MB

MLflow:
├── 실험: production-models
├── 런 ID: a1b2c3d4
├── 스테이지: Production
└── 메트릭: accuracy=0.94, f1=0.92

서빙:
├── 프레임워크: BentoML
├── 엔드포인트: /v1/models/classifier/predict
├── 배치 지원: ✅
└── 평균 레이턴시: 15ms

배포:
├── 플랫폼: Kubernetes
├── 레플리카: 3
├── HPA: 2-10 (CPU 70%)
└── 리소스: 2Gi RAM, 1 CPU

A/B 테스트:
├── v1: 90% 트래픽
├── v2: 10% 트래픽
└── 상태: 진행 중

모니터링:
✅ 예측 카운터
✅ 레이턴시 히스토그램
✅ 드리프트 감지
✅ 피처 분포
```

## 관련 명령어

- `/ai-rag` - RAG 시스템
- `/devops-k8s` - Kubernetes
- `/devops-monitoring` - 모니터링
