"
I check the samples of every layout a user can choose (`sampleSmall`, `sampleMedium`, `sampleLarge`): each is laid out with a layout of its class, they grow with their size, and they can be laid out; and their `sampleNested`, whose boxes each have their own layout of the class and link classes inside them only.
"
Class {
	#name : 'LmLayoutSamplesTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmLayoutSamplesTest >> sampleSelectors [

	^ #( #sampleSmall #sampleMedium #sampleLarge )
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testEverySampleUsesALayoutOfItsClass [

	LmLayout namedLayoutClasses do: [ :layoutClass |
		self sampleSelectors do: [ :selector | self assert: (layoutClass perform: selector) layout class identicalTo: layoutClass ] ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testGroupedClassesLeaveOutEmptyGroups [

	| graph |
	graph := LmLayout groupedClasses: {
		         ('Full' -> { Object }).
		         ('Empty' -> #(  )) }.
	self assert: (graph nodes collect: [ :each | each model ] as: Array) equals: {
		'Full'.
		Object }
]

{ #category : 'tests - nested' }
LmLayoutSamplesTest >> testNestedSampleBoxesDoNotShareTheirLayout [

	| boxes |
	boxes := LmTreeLayout sampleNested nodes reject: [ :each | each isLeaf ].
	self assert: boxes size > 1.
	self deny: boxes first layout identicalTo: boxes second layout
]

{ #category : 'tests - nested' }
LmLayoutSamplesTest >> testNestedSampleBoxesUseALayoutOfTheirClass [

	LmLayout namedLayoutClasses do: [ :layoutClass |
		layoutClass sampleNested nodes
			reject: [ :each | each isLeaf ]
			thenDo: [ :box | self assert: box layout class == layoutClass description: layoutClass name ] ]
]

{ #category : 'tests - nested' }
LmLayoutSamplesTest >> testNestedSampleLinksClassesToTheirSubclassesInsideTheirBox [

	| graph |
	graph := LmTreeLayout sampleNested.
	self assert: graph edges isNotEmpty.
	graph edges do: [ :each |
		self assert: each target model superclass identicalTo: each source model.
		self assert: each source parent identicalTo: each target parent ]
]

{ #category : 'tests - nested' }
LmLayoutSamplesTest >> testNestedSampleOfALayoutIgnoringEdgesHasNoEdges [

	self deny: LmGridLayout usesEdges.
	self assert: LmGridLayout sampleNested edges isEmpty
]

{ #category : 'tests - nested' }
LmLayoutSamplesTest >> testNestedSamplesCanBeLaidOut [

	LmLayout namedLayoutClasses do: [ :layoutClass |
		self assert: layoutClass sampleNested computeLayout extent > (0 @ 0) description: layoutClass name ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testOwnLargeSamplesCanBeLaidOut [

	LmLayout namedLayoutClasses
		select: [ :each | each class includesSelector: #sampleLarge ]
		thenDo: [ :layoutClass | self assert: layoutClass sampleLarge computeLayout extent > (0 @ 0) description: layoutClass name ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testSamplesGrowWithTheirSize [

	LmLayout namedLayoutClasses do: [ :layoutClass |
		| sizes |
		sizes := self sampleSelectors collect: [ :each | (layoutClass perform: each) nodes size ].
		self assert: sizes first < sizes second description: layoutClass name.
		self assert: sizes second < sizes third description: layoutClass name ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testSmallSamplesCanBeLaidOut [

	LmLayout namedLayoutClasses do: [ :layoutClass | self assert: layoutClass sampleSmall computeLayout extent > (0 @ 0) ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testSugiyamaSamplesFollowTheBendsOfLongEdges [

	self assert: LmSugiyamaLayout sampleMedium router class identicalTo: LmPolylineRouter
]
