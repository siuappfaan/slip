# Adds the launcher icon options to AndroidManifest.xml.
# Every icon (including the default) is an <activity-alias>; MainActivity itself no longer carries the LAUNCHER
# entry, so switching icons never disables the real activity.
import re,sys
p=sys.argv[1]
s=open(p,encoding='utf-8').read()
if 'android:name=".IconDefault"' in s:
    sys.exit(0)
m=re.search(r'<activity\b(?:(?!</activity>).)*?android:name="\.MainActivity"(?:(?!</activity>).)*?</activity>',s,re.S)
if not m:
    sys.exit('MainActivity not found in manifest')
act=m.group(0)
act2=re.sub(r'\s*<intent-filter>(?:(?!</intent-filter>).)*?android\.intent\.category\.LAUNCHER(?:(?!</intent-filter>).)*?</intent-filter>','',act,flags=re.S)
if act2==act:
    sys.exit('LAUNCHER entry not found')
s=s.replace(act,act2)
al=''
for name,res,on in(('IconDefault','ic_launcher','true'),('IconBold','ic_launcher_bold','false'),('IconGold','ic_launcher_gold','false'),('IconGoldBold','ic_launcher_goldbold','false')):
    al+=f'''
        <activity-alias
            android:name=".{name}"
            android:targetActivity=".MainActivity"
            android:enabled="{on}"
            android:exported="true"
            android:icon="@mipmap/{res}"
            android:roundIcon="@mipmap/{res}_round"
            android:label="@string/app_name">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity-alias>
'''
i=s.rindex('</application>')
s=s[:i]+al+'    '+s[i:]
open(p,'w',encoding='utf-8').write(s)
print('icon aliases added')
