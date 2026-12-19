# Деплой frontend и backend в Kubernetes

Клиент обращается к внешнему IP сервиса frontend на порту 80. Nginx передаёт запрос на `http://backend:8080`, сохраняя путь и параметры. Внутренний Service типа ClusterIP направляет соединение к одной из трёх готовых реплик Python-приложения. В ответе видны имя Pod, метод и путь.

| Компонент | Deployment | Service |
| --- | --- | --- |
| Backend | [3 реплики](backend-deployment.yaml) | [ClusterIP, порт 8080](backend-service.yaml) |
| Frontend | [1 реплика Nginx](frontend-deployment.yaml) | [LoadBalancer, порт 80](frontend-service.yaml) |

Kustomize создаёт две ConfigMap из `backend.py` и `default.conf`. Поэтому применяйте весь каталог командой `apply -k .`. Собирать и публиковать свои образы не требуется.

## Запуск в Minikube

Понадобятся запущенный Docker, Minikube, kubectl и curl. Выполните команды из корня проекта. Для работы используется отдельный профиль Minikube.

```sh
minikube start -p hw-k8s --driver=docker
kubectl --context hw-k8s apply -k .
kubectl --context hw-k8s rollout status deployment/backend --timeout=180s
kubectl --context hw-k8s rollout status deployment/frontend --timeout=180s
kubectl --context hw-k8s get deployments,pods,services -o wide
```

В отдельном терминале запустите туннель и оставьте его работать. Для порта 80 система может запросить пароль администратора.

```sh
minikube -p hw-k8s tunnel
```

## Проверка с компьютера вне кластера

В первом терминале дождитесь появления IP вместо `<pending>` в столбце EXTERNAL-IP у frontend. У backend внешний IP отсутствует. При использовании Docker на macOS адрес frontend может быть локальным для этого компьютера.

```sh
kubectl --context hw-k8s get svc
IP=$(kubectl --context hw-k8s get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
curl -fsS "http://$IP/hello?name=student"
echo
sh test.sh "http://$IP"
```

Пример ответа с условным именем Pod

```json
{"pod": "backend-7f6487ff98-w6nqk", "method": "GET", "path": "/hello?name=student"}
```

Скрипт делает 12 запросов и проверяет имя backend и путь с параметром в каждом ответе. Разные значения поля `pod` показывают, что отвечают разные реплики. Порядок ответов произвольный. Чтобы проверить готовность всех трёх реплик, сравните имена с выводом команд ниже. Ожидаются три Pod со статусом Ready и три готовых адреса в EndpointSlice.

```sh
kubectl --context hw-k8s get pods -l app=backend -o wide
kubectl --context hw-k8s get endpointslices -l kubernetes.io/service-name=backend -o wide
```

Если внешний адрес не появился, проверьте вывод туннеля. Для отдельной диагностики прокси запустите в другом терминале `kubectl --context hw-k8s port-forward svc/frontend 8081:80` и выполните `sh test.sh http://127.0.0.1:8081`. Этот способ обходит LoadBalancer.

## Остановка

Остановите туннель сочетанием Ctrl+C. Из каталога проекта выполните

```sh
kubectl --context hw-k8s delete -k .
minikube stop -p hw-k8s
```
