"""Integration test for the LOCAL Firestore emulator (demo-roomie only)."""
import http.client,json,time,base64,secrets
root='projects/demo-roomie/databases/(default)/documents'
house=''.join(secrets.choice('ABCDEFGHJKLMNPQRSTUVWXYZ23456789') for _ in range(18))
path='houses/'+house+'/entries/'
def enc(obj):
 return base64.urlsafe_b64encode(json.dumps(obj).encode()).decode().rstrip('=')
def request(uid,method,url,payload=None,expected=200):
 now=int(time.time())
 token=enc({'alg':'none','typ':'JWT'})+'.'+enc({'aud':'demo-roomie','iss':'https://securetoken.google.com/demo-roomie','sub':uid,'user_id':uid,'iat':now,'exp':now+3600,'firebase':{'sign_in_provider':'anonymous'}})+'.'
 c=http.client.HTTPConnection('127.0.0.1',8890,timeout=10)
 c.request(method,'/v1/'+root+url,json.dumps(payload) if payload else None,{'Authorization':'Bearer '+token,'Content-Type':'application/json'})
 r=c.getresponse();data=r.read()
 assert r.status==expected,(r.status,data[:900])
 print(uid,method,url.split('/')[-1],r.status)
def write(key,kind,**fields):
 fields.update(id=key,kind=kind,created=123,name='Ceyda')
 return {'update':{'name':root+'/'+path+key,'fields':{k:({'booleanValue':v} if isinstance(v,bool) else {'integerValue':str(v)} if isinstance(v,int) else {'stringValue':v}) for k,v in fields.items()}}}
def member(uid):return write(uid,'person',bio='',long=False,hair=0,outfit=1,skin=2,start=1320,end=420)
def commit(uid,docs,status=200):request(uid,'POST',':commit',{'writes':docs},status)
commit('alice',[write('home','settings',start=1320,end=420,limit=-35)]+[write('r'+str(i),'room') for i in range(4)]+[write('t%d%d'%(i,j),'task',room='r'+str(i)) for i in range(4) for j in range(3)]+[member('alice')])
request('bob','GET','/'+path+'home')
request('bob','GET','/'+path+'r0',expected=403)
commit('bob',[member('bob')])
commit('alice',[write('r0','room',owner_week='bob')])
request('bob','GET','/'+path+'r0')
request('bob','GET','/'+path[:-1])
request('eve','GET','/'+path+'r0',expected=403)
commit('eve',[write('r0','room')],403)
commit('bob',[member('alice')],403)
