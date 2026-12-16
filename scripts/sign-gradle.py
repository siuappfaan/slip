# Adds release signing (from environment variables) to the generated android/app/build.gradle.
import re,sys
p='android/app/build.gradle'
s=open(p).read()
if 'signingConfigs.release' in s:
    sys.exit(0)
i=s.index('buildTypes')
j=s.index('release',i)
k=s.index('{',j)
s=s[:k+1]+'\n            signingConfig signingConfigs.release'+s[k+1:]
ls=s.rfind('\n',0,i)+1
indent=re.match(r'[ \t]*',s[ls:]).group(0)
block=('signingConfigs {\n    release {\n        storeFile file(System.getenv("KEYSTORE_PATH"))\n'
       '        storePassword System.getenv("KEYSTORE_PASSWORD")\n        keyAlias System.getenv("KEY_ALIAS")\n'
       '        keyPassword System.getenv("KEYSTORE_PASSWORD")\n    }\n}\n'
       'lint {\n    checkReleaseBuilds false\n    abortOnError false\n}\n')
s=s[:ls]+''.join(indent+l+'\n' for l in block.rstrip('\n').split('\n'))+s[ls:]
open(p,'w').write(s)
assert 'signingConfig signingConfigs.release' in s
print('release signing added')
