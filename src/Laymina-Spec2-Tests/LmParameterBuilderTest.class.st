"
I check that `LmParameterBuilder` records one parameter of the right kind per message, in order, that its answer configures the parameter, that a layout class gets inherited parameters first, and that only an inheritable layout parameter accepts an `LmInheritedLayout`.
"
Class {
	#name : 'LmParameterBuilderTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Spec2-Tests',
	#package : 'Laymina-Spec2-Tests'
}

{ #category : 'tests' }
LmParameterBuilderTest >> testApplyDefaultToSetsTheDefaultOfOneParameter [

	| layout |
	layout := LmGridLayout new
		          columns: 9;
		          yourself.
	(LmGridLayout parameters detect: [ :each | each selector = #columns ]) applyDefaultTo: layout.
	self assert: layout columns equals: 4
]

{ #category : 'tests' }
LmParameterBuilderTest >> testApplyDefaultsToSetsEveryParameterToItsDefault [

	| builder layout |
	builder := LmParameterBuilder new.
	LmFlowLayout parametersOn: builder.
	layout := LmFlowLayout new
		          horizontalGap: 42;
		          nodesPerLine: 3;
		          yourself.
	builder applyDefaultsTo: layout.
	self assert: layout horizontalGap equals: 10.
	self assert: layout nodesPerLine equals: 0
]

{ #category : 'tests' }
LmParameterBuilderTest >> testEachMessageAddsAParameterOfItsKind [

	| builder |
	builder := LmParameterBuilder new.
	builder
		number: #a;
		boolean: #b;
		point: #c;
		choice: #d;
		layout: #e.
	self assert: (builder parameters collect: [ :each | each kind ] as: Array) equals: #( #number #boolean #point #choice #layout ).
	self assert: (builder parameters collect: [ :each | each selector ] as: Array) equals: #( #a #b #c #d #e )
]

{ #category : 'tests - inherited layout' }
LmParameterBuilderTest >> testInheritableLayoutParameterAcceptsTheInheritedLayout [

	self assert: ((LmParameter layout: #layout) beInheritable accepts: LmInheritedLayout new)
]

{ #category : 'tests - inherited layout' }
LmParameterBuilderTest >> testLayoutParameterRefusesTheInheritedLayout [

	self deny: ((LmParameter layout: #layout) accepts: LmInheritedLayout new)
]

{ #category : 'tests' }
LmParameterBuilderTest >> testLayoutParametersComeSuperclassFirst [

	self
		assert: (LmTreeLayout parameters collect: [ :each | each selector ] as: Array)
		equals: #( #parents #edgeDirection #horizontalGap #verticalGap #orientation )
]

{ #category : 'tests' }
LmParameterBuilderTest >> testTheAnswerConfiguresTheParameter [

	| builder |
	builder := LmParameterBuilder new.
	(builder number: #gap)
		label: 'Gap';
		default: 5.
	self assert: builder parameters first label equals: 'Gap'.
	self assert: builder parameters first default equals: 5
]
