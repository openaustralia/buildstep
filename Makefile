
all: build

heroku-24 heroku-26: heroku-%: Dockerfile
	docker build --platform linux/amd64 --build-arg STACK_VERSION=$* -t openaustralia/buildstep:$@ .

cedar-14: Dockerfile.cedar-14
	docker build -t openaustralia/buildstep:cedar-14 -f Dockerfile.cedar-14 .

heroku-18: Dockerfile.heroku-18
	docker build -t openaustralia/buildstep:heroku-18 -f Dockerfile.heroku-18 .

build-obsolete: heroku-18 cedar-14

build: heroku-24 heroku-26

	
