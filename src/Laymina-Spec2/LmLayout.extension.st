Extension { #name : 'LmLayout' }

{ #category : '*Laymina-Spec2' }
LmLayout class >> parameters [
	"Answer the LmParameter objects describing what a user can tune on my instances, as parametersOn: describes them."

	| builder |
	builder := LmParameterBuilder new.
	self parametersOn: builder.
	^ builder parameters
]
